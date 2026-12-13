/// Generic IMAP email provider adapter
///
/// This adapter provides IMAP support for multiple email providers:
/// - AOL Mail (MVP Phase 1)
/// - Yahoo Mail
/// - iCloud Mail
/// - Any custom IMAP server
///
/// Uses the `enough_mail` package for IMAP protocol implementation.
///
/// [ISSUE #145] Uses IMAP UIDs (not sequence IDs) for all message operations.
/// UIDs are persistent and do not change when messages are moved or deleted,
/// preventing the "100-delete limit" bug where sequence IDs would shift
/// after each delete, causing operations on wrong messages.
library;

import 'dart:async';
import '../../core/services/diagnostic_logger.dart';
import '../../core/services/imap_uid.dart';
import '../../core/services/content_text_extractor.dart';
import '../../core/services/scan_coordinator.dart';
import 'dart:io';

import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:logger/logger.dart';

import '../../core/models/batch_action_result.dart';
import '../../core/models/email_message.dart';
import '../../core/models/evaluation_result.dart';
import '../../core/security/auth_rate_limiter.dart';
import '../../core/security/imap_certificate_trust.dart';
import '../../core/security/imap_connect_diagnostics.dart';
import '../../core/storage/database_helper.dart';
import '../../core/storage/settings_store.dart';
import '../storage/secure_credentials_store.dart';
import 'custom_imap_settings.dart';
import 'spam_filter_platform.dart';
import 'email_provider.dart';

/// What a refused IMAP LOGIN means (Sprint 77 final review). See
/// [GenericIMAPAdapter.classifyLoginRefusal].
enum LoginRefusal {
  /// The server refused the credentials: a sign-in failure, counted by the
  /// SEC-22 rate limiter.
  credentials,

  /// The server could not serve the sign-in now (busy, unavailable, protocol
  /// error, timeout): a connection failure, NOT counted by the limiter.
  serverUnavailable,
}

/// Sprint 79 7.7.1 Q2: the server did not answer a command within its time
/// limit, and the adapter closed the session (see
/// `GenericIMAPAdapter._endSessionOnTimeout`). A [UserFacingConnectionException],
/// so `isSessionFatal` is true: the scan stops at once instead of sending
/// more commands into a connection that has stopped answering.
class ImapServerNotRespondingException extends UserFacingConnectionException {
  ImapServerNotRespondingException(this.command, [Object? cause])
      : super('IMAP $command: no response within the time limit; session '
            'closed', userText, cause);

  /// The IMAP command that got no answer, for the log.
  final String command;

  /// Shown on the scan result and in the background scan log.
  static const String userText = 'The email server stopped responding, so '
      'this scan stopped. The next scan will try again.';
}

/// Generic IMAP implementation for multiple email providers
class GenericIMAPAdapter with BatchOperationsMixin
    implements SpamFilterPlatform, MessagePresenceChecker {
  // Server target. Fixed at construction for AOL, Gmail (IMAP), Yahoo and
  // iCloud. For the Custom IMAP platform (platformId 'imap') these are replaced
  // from `Credentials.additionalParams` by [_resolveCustomServer] on every
  // loadCredentials call (F192, Sprint 77). The other platforms never read
  // those keys, so a stray key can never redirect AOL or Yahoo elsewhere.
  String _imapHost;
  int _imapPort;
  // The type has no plaintext member: a cleartext IMAP LOGIN cannot be
  // represented (Sprint 77 Q3).
  ImapEncryption _encryption;
  // Login name for a custom server; null means "use the email address".
  String? _customLoginName;
  final Logger _logger = Logger();

  @override
  final String platformId;

  @override
  final String displayName;

  /// Sprint 77 MV-Q5 (Harold: a prompt "should state what it actually is - an
  /// 'App Password' or a regular non-app 'Password'"): AOL, Yahoo, iCloud and
  /// Gmail IMAP take an app password; a Custom IMAP server takes the
  /// mailbox's normal password. Must equal the `PlatformRegistry` entry's
  /// `authMethod` (pinned by `auth_method_label_test.dart`).
  @override
  AuthMethod get supportedAuthMethod =>
      platformId == 'imap' ? AuthMethod.basicAuth : AuthMethod.appPassword;

  ImapClient? _imapClient;
  String? _currentMailbox;
  Credentials? _credentials;
  String? _deletedRuleFolder; // Folder to move deleted emails to (null = use default 'Trash')

  // [ISSUE #145] Track IMAP operations to detect and recover from connection drops
  int _operationCount = 0;
  static const int _reconnectThreshold = 50; // Reconnect every 50 operations to prevent server disconnects

  // [BUG-S40-1] Bulk UID MOVE tuning for AOL/Yahoo servers.
  //
  // AOL/Yahoo implement the IMAP MESSAGELIMIT extension (RFC 9738): a UID MOVE
  // that exceeds the server's per-command message limit moves only a SUBSET,
  // returns a tagged OK (not NO), and reports the unprocessed remainder via a
  // [MESSAGELIMIT n lowestUid] response code. enough_mail 2.1.7 does not parse
  // that response code, so a single large UID MOVE silently leaves the tail
  // behind. The fix is to send small chunks, verify each chunk actually left
  // the source folder, and loop the folder until no targeted UIDs remain.
  //
  // Chunk size is held well below AOL's advertised MESSAGELIMIT (1000) because
  // field reports show the EFFECTIVE per-command cap on the spam/Bulk folder is
  // far lower and variable (~19-211 observed). 50 balances throughput against
  // that cap; smaller is safer but slower.
  static const int _moveChunkSize = 50;
  // Delay between UID MOVE chunks on the same connection to stay under
  // command-frequency rate limits (Yahoo/AOL throttle rapid commands).
  static const Duration _moveChunkDelay = Duration(milliseconds: 250);
  // Max full passes over a source folder. Each pass re-moves any survivors.
  // Guards against an infinite loop if the server refuses a message outright.
  static const int _moveMaxPasses = 6;

  /// Create a generic IMAP adapter with custom settings
  GenericIMAPAdapter({
    required String imapHost,
    int imapPort = 993,
    ImapEncryption encryption = ImapEncryption.sslTls,
    String? displayName,
    String? platformId,
  })  : _imapHost = imapHost,
        _imapPort = imapPort,
        _encryption = encryption,
        displayName = displayName ?? 'IMAP Server',
        platformId = platformId ?? 'imap' {
    // STARTTLS exists only for Custom IMAP, through ImapTlsConnector (the
    // one path that refuses to send the password unless the upgrade
    // succeeds). A fixed-host provider is SSL/TLS only; refusing any other
    // combination here is what lets _connectAndLogin have no STARTTLS
    // branch of its own (Sprint 77 Phase 5.1.2 F-PRECHECK).
    if (this.platformId != 'imap' && encryption != ImapEncryption.sslTls) {
      throw ArgumentError.value(encryption, 'encryption',
          'only Custom IMAP (platform "imap") supports $encryption');
    }
  }

  /// Factory constructor for AOL Mail (Phase 1 MVP)
  factory GenericIMAPAdapter.aol() {
    return GenericIMAPAdapter(
      imapHost: 'imap.aol.com',
      imapPort: 993,
      displayName: 'AOL Mail',
      platformId: 'aol',
    );
  }

  /// Factory constructor for Gmail via IMAP (App Password auth)
  ///
  /// [ISSUE #178] Gmail Dual-Auth: Allows Gmail access via IMAP with
  /// an app password instead of OAuth 2.0. Useful when Google Sign-In
  /// is unavailable or the user prefers app password authentication.
  factory GenericIMAPAdapter.gmail() {
    return GenericIMAPAdapter(
      imapHost: 'imap.gmail.com',
      imapPort: 993,
      displayName: 'Gmail (IMAP)',
      platformId: 'gmail-imap',
    );
  }

  /// Factory constructor for Yahoo Mail
  factory GenericIMAPAdapter.yahoo() {
    return GenericIMAPAdapter(
      imapHost: 'imap.mail.yahoo.com',
      imapPort: 993,
      displayName: 'Yahoo Mail',
      platformId: 'yahoo',
    );
  }

  /// Factory constructor for iCloud Mail
  factory GenericIMAPAdapter.icloud() {
    return GenericIMAPAdapter(
      imapHost: 'imap.mail.me.com',
      imapPort: 993,
      displayName: 'iCloud Mail',
      platformId: 'icloud',
    );
  }

  /// Factory constructor for custom IMAP server
  factory GenericIMAPAdapter.custom({
    String imapHost = '',
    int imapPort = 993,
    ImapEncryption encryption = ImapEncryption.sslTls,
  }) {
    return GenericIMAPAdapter(
      imapHost: imapHost,
      imapPort: imapPort,
      encryption: encryption,
      displayName: 'Custom IMAP',
      platformId: 'imap',
    );
  }

  @override
  void setDeletedRuleFolder(String? folderName) {
    _deletedRuleFolder = folderName;
    _logger.d('Set deleted rule folder to: ${folderName ?? "Trash (default)"}');
  }

  @override
  Future<void> loadCredentials(Credentials credentials) async {
    // F192 (Sprint 77): a Custom IMAP account carries its server in
    // `credentials.additionalParams`. Resolve it FIRST, so a missing or
    // invalid setting fails with a clear message before the rate limiter
    // touches the database and before any socket is opened.
    if (platformId == 'imap') {
      _resolveCustomServer(credentials);
    }

    // SEC-22 (Sprint 33): check rate limiter before attempting sign-in so a
    // blocked account never touches the network.
    final rateLimiter = AuthRateLimiter(DatabaseHelper());
    final rateLimitAccountId = '$platformId-${credentials.email}';
    await rateLimiter.assertNotBlocked(rateLimitAccountId);

    try {
      _credentials = credentials;
      _operationCount = 0;

      // The one connect-and-login path (also used by _checkAndReconnect).
      await _connectAndLogin(credentials);

      _logger.i('[IMAP] Successfully authenticated to $displayName');

      // SEC-22: successful auth clears any accrued failure count.
      await rateLimiter.recordSuccess(rateLimitAccountId);
      // R-4 (Sprint 83): a successful sign-in clears "Sign In Again".
      await _setSignInRequired(credentials, false);

      // Log server capabilities for diagnostics (custom keyword support, etc.)
      final capabilities = _imapClient?.serverInfo.capabilities ?? [];
      _logger.i('[IMAP] Server capabilities: ${capabilities.map((c) => c.name).toList()}');
    } catch (e) {
      _logger.e('[IMAP] Failed to load credentials: $e');
      if (e is AuthenticationException) {
        // SEC-22: server rejected credentials -> count as a failed attempt.
        await _recordSignInFailure(credentials);
        // Propagate explicit authentication failures
        rethrow;
      }

      // F192 (Sprint 77): a connection failure that already carries its own
      // user-facing sentence (STARTTLS refused) passes through unchanged.
      // Without this it would be re-wrapped below and the sentence lost.
      // q26 (Sprint 87): a greeting stall keeps its own type and sentence.
      if (e is UserFacingConnectionException || e is ImapGreetingStallException) {
        rethrow;
      }

      // Map handshake and network errors to connection failures so the UI
      // reports the real root cause instead of "Authentication failed".
      if (e is HandshakeException) {
        throw _handshakeFailure(e);
      }
      if (e is SocketException || e is TimeoutException) {
        throw ConnectionException('Network connection failed: ${e.toString()}', e);
      }

      // Fallback: treat other errors as connection failures
      // [UPDATED] Include underlying error details in message for better debugging
      throw ConnectionException('IMAP connection failed: ${e.toString()}', e);
    }
  }

  /// F192 (Sprint 77): replace the server target from the account's stored
  /// settings. Called only for the Custom IMAP platform.
  ///
  /// Fails with a [UserFacingConnectionException] when the host is blank, the
  /// port is out of range, or the encryption value is missing or unknown. It
  /// NEVER falls back to a default: a corrupted setting must not become a
  /// guess about where to send a password, or whether to protect it.
  void _resolveCustomServer(Credentials credentials) {
    final settings = CustomImapSettings.tryFromParams(credentials.additionalParams);
    if (settings == null) {
      throw UserFacingConnectionException(
        'Server not configured: custom IMAP settings are missing or invalid',
        'This account has no valid server settings. Remove the account and add '
        'it again with the server name, port and encryption.',
      );
    }
    _imapHost = settings.host;
    _imapPort = settings.port;
    _encryption = settings.encryption;
    final username = settings.username.trim();
    _customLoginName = username.isEmpty ? null : username;
    _trustedCertSha256 = settings.trustedCertificateSha256;
  }

  /// SEC-8b (ADR-0046): fingerprint of the certificate trusted for this
  /// Custom IMAP account. Set from the stored settings on every
  /// [loadCredentials]; refreshed in memory when the device trusts a new
  /// certificate, so a reconnect in the same session uses the latest one.
  String? _trustedCertSha256;

  /// SEC-8b: writes a refreshed fingerprint for [accountId]. Defaults to the
  /// secure store; tests replace it. Called only for a certificate the DEVICE
  /// trusts (never for a user-accepted one, which the form saves itself).
  @visibleForTesting
  static Future<void> Function(String accountId, String sha256Hex)
      recordTrustedCertificate = (accountId, sha256Hex) =>
          SecureCredentialsStore()
              .saveImapTrustedCertificate(accountId, sha256Hex);

  /// SEC-8b: check a Custom IMAP server's certificate WITHOUT signing in.
  ///
  /// Used by the setup form's Save, so the "Trust this server?" dialog
  /// appears before an account is stored. Opens the connection with the same
  /// [ImapTlsConnector] path as [loadCredentials], reads the certificate,
  /// and closes. No LOGIN is sent. Returns the certificate the server
  /// presented when it was accepted (by the device, or because it matches
  /// the fingerprint in [credentials]); throws
  /// [ServerCertificateNotTrustedException] when it was not.
  Future<ServerCertificateInfo> probeServerCertificate(
      Credentials credentials) async {
    if (platformId != 'imap') {
      throw StateError('probeServerCertificate is for Custom IMAP only');
    }
    _resolveCustomServer(credentials);
    final ImapTlsConnection connection;
    try {
      connection = await ImapTlsConnector.connect(
        host: _imapHost,
        port: _imapPort,
        encryption: _encryption,
        trustedFingerprint: _trustedCertSha256,
      );
    } on HandshakeException catch (e) {
      // Same sentence as loadCredentials, so Save names the reason too.
      throw _handshakeFailure(e);
    }
    try {
      await connection.client.disconnect();
    } catch (_) {
      // The probe is finished; a failed close changes nothing.
    }
    return connection.certificate;
  }

  /// The exception a TLS handshake failure becomes, for [loadCredentials] and
  /// for [probeServerCertificate] (Save) alike -- ONE mapping, so Save blocks
  /// with the same named reason a connection shows (Sprint 77 Phase 5.1.2).
  /// A custom server is the one place a certificate failure is likely to be
  /// the user's to understand (self-signed, wrong name), so it gets a plain
  /// sentence instead of "check your internet connection".
  ConnectionException _handshakeFailure(HandshakeException e) {
    if (platformId == 'imap') {
      return UserFacingConnectionException(
        'TLS certificate validation failed: ${e.toString()}',
        'The server certificate could not be verified, so the app did not '
        'connect or send your password. Check the server name and the '
        'encryption setting.',
        e,
      );
    }
    return ConnectionException('TLS certificate validation failed: ${e.toString()}', e);
  }

  /// The login name for [credentials]: the custom account's own username when
  /// one was entered, otherwise the email address (every other provider).
  String _loginNameFor(Credentials credentials) =>
      _customLoginName ?? credentials.email;

  /// THE one place this adapter connects and signs in. [loadCredentials] and
  /// [_checkAndReconnect] both call it, so a connection rule exists once.
  ///
  /// SEC-8b (certificate trust for custom servers) extends THIS method: it is
  /// the single point where a client is created and a socket is opened.
  ///
  /// Encryption (Sprint 77 Q3):
  /// - [ImapEncryption.sslTls]: TLS from the first byte.
  /// - [ImapEncryption.startTls]: Custom IMAP only. [ImapTlsConnector]
  ///   connects in plain text, sends STARTTLS itself, and refuses (the
  ///   password is never sent) unless the upgrade succeeds. The constructor
  ///   refuses STARTTLS for every other platform, so the enough_mail path
  ///   below is always SSL/TLS. (An earlier STARTTLS branch on that path,
  ///   using the library's `startTls()`, was unreachable for that reason and
  ///   was removed at Sprint 77 Phase 5.1.2.)
  ///
  /// Certificate checking (SEC-8b, ADR-0046):
  /// - Custom IMAP (platform 'imap'): [ImapTlsConnector] opens the socket
  ///   itself, for SSL/TLS and for STARTTLS, and applies trust-on-first-use:
  ///   a certificate the device trusts is accepted (and its fingerprint
  ///   recorded); one it does not trust is accepted ONLY when it matches the
  ///   fingerprint the user accepted, otherwise the handshake is aborted with
  ///   [ServerCertificateNotTrustedException] before any command is sent.
  ///   (An earlier comment here said enough_mail offered no certificate hook;
  ///   it does -- `onBadCertificate` and `ClientBase.connect(socket)` -- but
  ///   its STARTTLS upgrade passes no callback, which is why the connector
  ///   performs STARTTLS itself.)
  /// - AOL, Gmail (IMAP), Yahoo, iCloud: enough_mail's `connectToServer`,
  ///   normal platform validation only, no pin (Q4: leaf certificates
  ///   rotate). An untrusted certificate fails the handshake.
  Future<void> _connectAndLogin(Credentials credentials) async {
    _logger.i('[IMAP] Connecting to $_imapHost:$_imapPort (${_encryption.label})');

    final ImapClient client;
    if (platformId == 'imap') {
      final connection = await ImapTlsConnector.connect(
        host: _imapHost,
        port: _imapPort,
        encryption: _encryption,
        trustedFingerprint: _trustedCertSha256,
      );
      client = connection.client;
      _imapClient = client;
      await _rememberDeviceTrustedCertificate(connection, credentials);
    } else {
      // Sprint 79 R-8: a stalled command fails after kImapResponseTimeout
      // instead of hanging the scan (see the constant).
      // F371 (Sprint 87): a GreetingAwareImapClient (the same constructor
      // arguments as before), so the greeting can be bounded below.
      final greetingClient = GreetingAwareImapClient();
      client = greetingClient;
      _imapClient = client;

      // Always SSL/TLS here: the constructor refuses any other encryption for
      // a platform other than 'imap', and only 'imap' changes it later
      // (_resolveCustomServer). Never a cleartext connect.
      //
      // F347 (Sprint 86): a TimeoutException or SocketException is logged with
      // the phase and network type and rethrown unchanged. `connectToServer`
      // hides the TCP/TLS split, so that part is the inferred `tcp+tls`; the
      // 20 s limit is the library default (enough_mail 2.1.7
      // client_base.dart:103), not changed here.
      //
      // F371 (Sprint 87): the greeting is bounded too. The library waits for it
      // with NO timeout (client_base.dart:117-121) and a connection that closes
      // during it never completes that wait (imap_client.dart:331-336), so a
      // greeting stall used to give no exception and no F347 line.
      // `connectAndAwaitGreeting` waits on the greeting itself for
      // [providerGreetingTimeout]: a stall is a `TimeoutException` (socket
      // closed first), a close is a `SocketException`; both are mapped in
      // loadCredentials like a connect timeout, and the diagnostic line says
      // `phase=greeting`. Custom IMAP bounds its greeting the same way in
      // `ImapTlsConnector`. Shared Dart: the same on Windows, Android, iPhone.
      //
      // q26 (Sprint 87): a timeout or close AFTER the socket connected is a
      // greeting stall and gets its own sentence. It is converted OUTSIDE
      // traceConnect, because traceConnect reports only a TimeoutException or
      // SocketException; it snapshots phase=greeting before its rethrow and
      // writes the F347 line in the background (flush before exit).
      ImapConnectTrace? seen;
      try {
        await ImapConnectDiagnostics.traceConnect<void>(
          host: _imapHost,
          port: _imapPort,
          providerPath: true,
          body: (trace) {
            seen = trace;
            return greetingClient.connectAndAwaitGreeting(
              _imapHost,
              _imapPort,
              greetingTimeout: providerGreetingTimeout,
              onGreetingStart: () => trace.begin('greeting'),
            );
          },
        );
      } on Exception catch (e) {
        final stall = greetingStall(e, seen?.currentPhase);
        if (stall != null) throw stall;
        rethrow;
      }
    }

    _logger.i('[IMAP] IMAP login attempt for $displayName');
    try {
      await _login(client, credentials);
    } catch (_) {
      // Sprint 77 final review: no unauthenticated client may survive a
      // failed LOGIN. Before this, `_imapClient` kept the connected but
      // signed-out client and `_operationCount` stayed at the reconnect
      // threshold, so EVERY later operation in the scan went through
      // `_checkAndReconnect` again and sent LOGIN again -- repeated
      // wrong-password attempts that the SEC-22 limiter never saw. With no
      // client, `_checkAndReconnect` returns at its `_imapClient == null`
      // guard and the operations fail as "not connected" instead.
      await _discardClient(client);
      rethrow;
    }
  }

  /// Sprint 77 final review: drop [client] once its session is lost -- a
  /// refused or unfinished sign-in, or (Sprint 79 7.7.1 Q2) a command the
  /// server did not answer in time. The ONE place the adapter's session is
  /// cleared that way; the socket close is best effort (the session is
  /// unusable whether or not it closes) and bounded, because closing a socket
  /// whose peer has stopped answering must not become the next hang.
  Future<void> _discardClient(ImapClient client) async {
    _imapClient = null;
    _currentMailbox = null;
    try {
      await client.disconnect().timeout(_discardCloseLimit);
    } catch (e) {
      _logger.w('[IMAP] Could not close the lost connection (the client is '
          'discarded either way): $e');
    }
  }

  static const Duration _discardCloseLimit = Duration(seconds: 10);

  /// F371: how long a provider connect (AOL, Gmail IMAP, Yahoo, iCloud) waits
  /// for the server greeting. Tests shorten it.
  @visibleForTesting
  static Duration providerGreetingTimeout = kImapGreetingTimeout;

  /// q26 (Sprint 87): the [ImapGreetingStallException] for [error] when the
  /// connect failed in the `greeting` phase (TCP and TLS done, no greeting in
  /// time, or the connection closed before it); otherwise `null`, and the
  /// caller rethrows [error] unchanged. Any other phase is a network failure
  /// and keeps the "check your internet connection" text.
  @visibleForTesting
  static ImapGreetingStallException? greetingStall(
      Object error, String? phase) {
    if (phase != 'greeting') return null;
    if (error is! TimeoutException && error is! SocketException) return null;
    return ImapGreetingStallException(
        'IMAP server sent no greeting: ${error.runtimeType}', error);
  }

  /// Sends LOGIN and maps a refusal to the right exception.
  ///
  /// enough_mail raises [ImapException] for ANY non-OK tagged reply to LOGIN,
  /// and its `message` is the reply text (for a `NO` reply without the
  /// leading "NO ", for a `BAD` reply including "BAD"). That covers a wrong
  /// password, and also a server that is busy or unavailable while the
  /// password is correct. [classifyLoginRefusal] tells them apart:
  /// - a password refusal becomes [AuthenticationException] ("Sign-in
  ///   failed", counted by the SEC-22 limiter -- Sprint 77 MV step 3a);
  /// - a busy or unavailable server becomes [UserFacingConnectionException],
  ///   which is NOT counted (Sprint 77 final review: a correct password must
  ///   not move an account toward lockout because the server was busy).
  ///
  /// Timeouts: enough_mail turns a response timeout into
  /// `ImapException('timeout')` ONLY when the client was built with a
  /// `defaultResponseTimeout`. Since Sprint 79 (R-8) both clients are
  /// (`kImapResponseTimeout`, the `ImapClient` here and
  /// `GreetingAwareImapClient` in ImapTlsConnector), so a login that stalls
  /// ends with that message -- classified as a connection failure, never as a
  /// wrong password. A network failure
  /// during LOGIN is a `SocketException`, not an [ImapException], and keeps
  /// its connection meaning in [loadCredentials]. A timeout on any LATER
  /// command ends the session ([_endSessionOnTimeout], 7.7.1 Q2).
  Future<void> _login(ImapClient client, Credentials credentials) async {
    try {
      await client.login(
        _loginNameFor(credentials),
        credentials.password ?? '',
      );
    } on ImapException catch (e) {
      switch (classifyLoginRefusal(e.message)) {
        case LoginRefusal.credentials:
          throw AuthenticationException('IMAP login rejected: ${e.message}', e);
        case LoginRefusal.serverUnavailable:
          throw UserFacingConnectionException(
            'IMAP login not completed, server busy or unavailable: ${e.message}',
            loginServerUnavailableMessage,
            e,
          );
      }
    }
  }

  /// Shown when the server could not complete a sign-in for a reason that is
  /// not the password (Sprint 77 final review).
  static const String loginServerUnavailableMessage =
      'The email server could not complete the sign-in right now. It did not '
      'say your password was wrong. Try again later.';

  /// RFC 5530 response codes that mean the credentials were refused.
  static const Set<String> _credentialRefusalCodes = {
    'AUTHENTICATIONFAILED',
    'AUTHORIZATIONFAILED',
    'EXPIRED',
  };

  /// RFC 5530 response codes that mean the server could not serve the
  /// sign-in now, whatever the password (busy, overloaded, in use, broken).
  static const Set<String> _serverUnavailableCodes = {
    'UNAVAILABLE',
    'LIMIT',
    'INUSE',
    'SERVERBUG',
  };

  static final RegExp _responseCode = RegExp(r'^\[([A-Z0-9-]+)');
  static final RegExp _tooManyConnections =
      RegExp(r'too many\b.*\bconnections', caseSensitive: false);

  /// Sprint 77 final review: classify the text of a refused LOGIN
  /// ([ImapException.message]). Pure, so the whole table is unit-tested.
  ///
  /// Order matters and is part of the contract:
  /// 1. empty, `timeout`, or a `BAD` reply -> [LoginRefusal.serverUnavailable]
  ///    (nothing here says the password was wrong);
  /// 2. a credential code (AUTHENTICATIONFAILED, AUTHORIZATIONFAILED,
  ///    EXPIRED) -> [LoginRefusal.credentials];
  /// 3. a server code (UNAVAILABLE, LIMIT, INUSE, SERVERBUG), or text such as
  ///    "too many connections" / "too many simultaneous connections" ->
  ///    [LoginRefusal.serverUnavailable];
  /// 4. a `NO` reply with any OTHER response code (for example `[ALERT]`) ->
  ///    [LoginRefusal.credentials]. A deliberate choice: the server refused
  ///    this LOGIN and did not say it was busy, so "check your sign-in
  ///    details" is the closer message (this keeps the behavior from before
  ///    this classification);
  /// 5. a `NO` reply with no response code (the common plain "LOGIN failed")
  ///    -> [LoginRefusal.credentials].
  @visibleForTesting
  static LoginRefusal classifyLoginRefusal(String? serverText) {
    final text = (serverText ?? '').trim();
    final upper = text.toUpperCase();
    if (upper.isEmpty || upper == 'TIMEOUT' || upper.startsWith('BAD')) {
      return LoginRefusal.serverUnavailable;
    }
    final code = _responseCode.firstMatch(upper)?.group(1);
    if (code != null && _credentialRefusalCodes.contains(code)) {
      return LoginRefusal.credentials;
    }
    if ((code != null && _serverUnavailableCodes.contains(code)) ||
        _tooManyConnections.hasMatch(text)) {
      return LoginRefusal.serverUnavailable;
    }
    return LoginRefusal.credentials;
  }

  /// SEC-8b: when the DEVICE trusted the certificate and it differs from the
  /// stored fingerprint, record the new one, so a later switch to a
  /// certificate the device does not trust reads as "changed", not "new".
  ///
  /// A certificate accepted only by fingerprint is already the stored one.
  /// Recording is best effort: the connection is already verified, so a
  /// failed write is logged as a warning and the connection continues; the
  /// only cost is that a later untrusted certificate is reported as "not
  /// trusted" instead of "changed" (still blocked either way).
  Future<void> _rememberDeviceTrustedCertificate(
      ImapTlsConnection connection, Credentials credentials) async {
    final presented = connection.certificate.sha256Hex;
    if (!connection.platformTrusted || presented == _trustedCertSha256) {
      return;
    }
    _trustedCertSha256 = presented;
    final accountId = credentials.additionalParams?['accountId'];
    if (accountId == null || accountId.isEmpty) {
      // An unsaved account (setup form): the form stores it on Save.
      return;
    }
    try {
      await recordTrustedCertificate(accountId, presented);
      _logger.i('[IMAP] Recorded device-trusted certificate '
          '${connection.certificate.shortFingerprint}... for this account');
    } catch (e) {
      _logger.w('[IMAP] Could not record the server certificate '
          'fingerprint (connection unaffected): $e');
    }
  }

  /// F177 (Sprint 62): [onBatch], when provided, receives each
  /// [fetchBatchSize]-bounded batch of messages as it is fetched (with
  /// fetched-so-far / total-UIDs progress for the CURRENT folder) and the
  /// returned list is empty -- the caller owns per-batch processing so no
  /// full-folder list is ever retained. Without [onBatch] the pre-F177
  /// list-returning contract is unchanged (fetching is still internally
  /// batched).
  @override
  Future<List<EmailMessage>> fetchMessages({
    required int daysBack,
    required List<String> folderNames,
    Future<void> Function(
      List<EmailMessage> batch,
      int fetchedSoFar,
      int totalUids,
    )? onBatch,
  }) async {
    if (_imapClient == null) {
      _logger.e('[IMAP] fetchMessages called but _imapClient is NULL');
      throw ConnectionException('Not connected - call loadCredentials first');
    }

    final messages = <EmailMessage>[];
    final sinceDate = daysBack > 0
        ? DateTime.now().subtract(Duration(days: daysBack))
        : null;

    _logger.i('[IMAP] fetchMessages: daysBack=$daysBack, sinceDate=$sinceDate, folders=$folderNames');
    _logger.i('[IMAP] fetchMessages: _imapClient connected=${_imapClient != null}, currentMailbox=$_currentMailbox');

    for (final folderName in folderNames) {
      try {
        _logger.i('[IMAP] fetchMessages: Selecting mailbox "$folderName"...');
        await _selectMailbox(folderName);
        _logger.i('[IMAP] fetchMessages: Mailbox "$folderName" selected, currentMailbox=$_currentMailbox');

        // [ISSUE #145] Use UID SEARCH for stable message identifiers
        final searchCriteria = sinceDate != null
            ? 'SINCE ${_formatImapDate(sinceDate)}'
            : 'ALL';
        _logger.i('[IMAP] fetchMessages: UID SEARCH criteria="$searchCriteria" in "$folderName"');

        final searchResult = await _uidSearch(
          searchCriteria: searchCriteria,
        );

        _logger.i('[IMAP] fetchMessages: Search result: ${_describeSequence(searchResult.matchingSequence)}');

        if (searchResult.matchingSequence == null ||
            searchResult.matchingSequence!.isEmpty) {
          _logger.i('[IMAP] fetchMessages: No messages found in "$folderName" (matchingSequence null or empty)');
          continue;
        }

        _logger.i('[IMAP] fetchMessages: Found ${_describeSequence(searchResult.matchingSequence)} in "$folderName"');

        // [ISSUE #145] Fetch message details using UID FETCH
        // (F177: internally batched; streams to onBatch when provided)
        final fetchedMessages = await _fetchMessageDetails(
          searchResult.matchingSequence!,
          folderName,
          onBatch: onBatch,
        );

        _logger.i('[IMAP] fetchMessages: Fetched ${fetchedMessages.length} message details from "$folderName"');
        messages.addAll(fetchedMessages);
      } on ScanCancelledException {
        // F224 (Sprint 73), Phase 5.1.1 review C-1: a cancel must NOT be
        // swallowed here.
        //
        // This is the SECOND per-folder catch on the cancellation path, and it
        // sits BELOW the scanner's. The scanner's own per-folder handler was
        // fixed first and never saw the exception: `_fetchMessageDetails`
        // awaits `onBatch` -- the scanner's `batchSink` -- from inside THIS
        // try, so the throw unwound to here and stopped.
        //
        // The damage was worse than "cancel does nothing": the flag stays set,
        // so every REMAINING folder throws at its first batch and is swallowed
        // too, each returning zero messages. The scan then "completes"
        // normally and reports a near-empty mailbox.
        //
        // Recorded because it generalises: fixing ONE instance of a swallow
        // does not fix the class. Both layers had the same
        // continue-on-folder-error shape and only the lower one was on the
        // path that matters.
        rethrow;
      } catch (e, st) {
        // Sprint 79 7.7.1 H-1: log and RETHROW. This catch used to continue
        // to the next folder, but every production caller passes ONE folder
        // (`EmailScanner._fetchFolderMessagesImap` and the generic full-fetch
        // path), so "continue" returned an empty list: a SEARCH or FETCH that
        // timed out (R-8), or a dropped connection, read as a clean empty
        // folder with errors=0, and the scan completed and notified. The
        // scanner's per-folder handler owns continue-on-error: it rethrows
        // session failures, skips a folder that does not exist (F202), and
        // records any other failure (F174). The incremental path below
        // already rethrows; both paths now behave the same.
        _logger.e('[IMAP] fetchMessages: ERROR fetching from "$folderName": $e\n$st');
        rethrow;
      }
    }

    _logger.i('[IMAP] fetchMessages: COMPLETE - Total messages fetched across all folders: ${messages.length}');
    return messages;
  }

  /// Sprint 38 Round 1 (extending F6c Phase 2 to IMAP): fetch only messages
  /// with a UID strictly greater than [startUid] in [folderName]. Returns
  /// the list of new emails plus the new highest-UID-seen for the caller
  /// to persist as the next scan's cursor.
  ///
  /// Used by EmailScanner._fetchFolderMessages for the per-folder
  /// incremental scan path. Unlike Gmail's history.list (which is
  /// account-wide and has a ~7-day expiry window), IMAP UID cursors are
  /// per-mailbox and never "expire" -- UIDs are monotonically increasing
  /// per RFC 3501 (subject to UIDVALIDITY changes; not handled in V1
  /// because UIDVALIDITY changes are rare for established mailboxes).
  ///
  /// Returns ImapIncrementalFetchResult.empty() when no new UIDs exist
  /// (caller still persists the cursor, which advances on every server
  /// state change). Throws on connection errors.
  /// F177 (Sprint 62): [onBatch] as on [fetchMessages] -- when provided,
  /// batches stream to the caller and the result's `emails` list is empty
  /// (the `newCursor` is still returned and correct).
  Future<ImapIncrementalFetchResult> fetchMessagesIncremental({
    required int startUid,
    required String folderName,
    Future<void> Function(
      List<EmailMessage> batch,
      int fetchedSoFar,
      int totalUids,
    )? onBatch,
  }) async {
    if (_imapClient == null) {
      _logger.e('[IMAP] fetchMessagesIncremental called but _imapClient is NULL');
      throw ConnectionException('Not connected - call loadCredentials first');
    }

    _logger.i('[IMAP] fetchMessagesIncremental: startUid=$startUid, folder=$folderName');

    try {
      await _selectMailbox(folderName);

      // UID lastUid+1:* = "every UID strictly greater than lastUid up
      // through the end of the mailbox". Standard RFC 3501 syntax.
      final lowerBound = startUid + 1;
      final searchCriteria = 'UID $lowerBound:*';
      _logger.i('[IMAP] fetchMessagesIncremental: UID SEARCH criteria="$searchCriteria"');

      final searchResult = await _uidSearch(
        searchCriteria: searchCriteria,
      );

      final sequence = searchResult.matchingSequence;
      if (sequence == null || sequence.isEmpty) {
        _logger.i('[IMAP] fetchMessagesIncremental: no new UIDs since $startUid');
        return ImapIncrementalFetchResult.empty(newCursor: startUid);
      }

      // Compute the new cursor BEFORE the per-message fetch in case any
      // individual message fetch fails -- we still want to advance the
      // cursor past the IDs we successfully discovered, since rerunning
      // the search next time would just discover them again.
      var maxUid = startUid;
      for (final id in sequence.toList()) {
        if (id > maxUid) maxUid = id;
      }

      _logger.i('[IMAP] fetchMessagesIncremental: found ${sequence.length} new UIDs in $folderName (new cursor=$maxUid)');

      final fetched =
          await _fetchMessageDetails(sequence, folderName, onBatch: onBatch);
      _logger.i('[IMAP] fetchMessagesIncremental: fetched ${fetched.length} message details');

      return ImapIncrementalFetchResult(
        emails: fetched,
        newCursor: maxUid,
      );
    } catch (e, st) {
      _logger.e('[IMAP] fetchMessagesIncremental ERROR for $folderName: $e\n$st');
      rethrow;
    }
  }

  /// Sprint 38 Round 1: returns the current highest UID in [folderName],
  /// or null if the folder is empty / not selectable. Used by
  /// EmailScanner._fetchFolderMessages to capture an initial cursor
  /// AFTER a full first-scan so subsequent scans can run incrementally.
  Future<int?> getCurrentMaxUid(String folderName) async {
    if (_imapClient == null) {
      _logger.e('[IMAP] getCurrentMaxUid called but _imapClient is NULL');
      throw ConnectionException('Not connected - call loadCredentials first');
    }
    try {
      await _selectMailbox(folderName);
      // UID 1:* matches every existing UID; we then take the max.
      final searchResult = await _uidSearch(
        searchCriteria: 'UID 1:*',
      );
      final seq = searchResult.matchingSequence;
      if (seq == null || seq.isEmpty) {
        _logger.i('[IMAP] getCurrentMaxUid: $folderName is empty');
        return 0; // cursor of 0 means "next scan picks up everything from UID 1"
      }
      var maxUid = 0;
      for (final id in seq.toList()) {
        if (id > maxUid) maxUid = id;
      }
      _logger.i('[IMAP] getCurrentMaxUid: $folderName -> $maxUid');
      return maxUid;
    } catch (e) {
      _logger.e('[IMAP] getCurrentMaxUid ERROR for $folderName: $e');
      // 7.7.1 Q2: a session failure is not "no cursor".
      if (isSessionFatal(e)) rethrow;
      return null;
    }
  }

  /// F276 (Sprint 80): which of [ids] (UIDs) still exist in [folderName], with
  /// one `UID SEARCH UID a,b,c` per chunk in the open session. A UID belongs to
  /// one folder, so a message moved elsewhere reads as absent. Ids that are not
  /// integer UIDs are left out of the result (no answer). SEARCH goes through
  /// [_uidSearch], so a server that stops answering ends the session as
  /// everywhere else (session-fatal, rethrown by the caller).
  @override
  Future<Map<String, MessagePresence>> checkMessagesPresent({
    required String folderName,
    required List<String> ids,
  }) async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected - call loadCredentials first');
    }
    final uids = <int>[];
    for (final id in ids) {
      final uid = parseImapUid(id,
          folderName: folderName, context: 'IMAP/checkMessagesPresent');
      if (uid != null && uid > 0) uids.add(uid);
    }
    final result = <String, MessagePresence>{};
    if (uids.isEmpty) return result;
    await _selectMailbox(folderName);
    const chunkSize = 200;
    for (var i = 0; i < uids.length; i += chunkSize) {
      final chunk = uids.sublist(
          i, i + chunkSize < uids.length ? i + chunkSize : uids.length);
      final searchResult =
          await _uidSearch(searchCriteria: 'UID ${chunk.join(',')}');
      final found = searchResult.matchingSequence?.toList().toSet() ?? <int>{};
      for (final uid in chunk) {
        result['$uid'] =
            found.contains(uid) ? MessagePresence.present : MessagePresence.absent;
      }
    }
    return result;
  }

  /// S38-CI-4 (Sprint 39): return the SMALLEST UID in [folderName] whose
  /// message arrived on or after [since] -- the "UID floor" for the
  /// configured `daysBack` retention window.
  ///
  /// EmailScanner uses this floor to CAP the oldest-no-rule cursor so a
  /// no-rule UID older than `now - daysBack` is not persisted as the
  /// cursor and therefore ages out of the backlog (see
  /// EmailScanner._updateOldestNoRuleCursors). One lookup per folder per
  /// scan: the result is cached by the caller for the scan duration.
  ///
  /// Mirrors [getCurrentMaxUid] but searches `UID SEARCH SINCE <date>`
  /// (RFC 3501 section 6.4.4) and takes the minimum matching UID instead
  /// of the maximum. The IMAP `SINCE` key matches the message internal
  /// date (server receipt date) with date granularity, consistent with
  /// how [fetchMessages] applies the same `daysBack` window.
  ///
  /// Returns null when no message matches (the window is empty) or on any
  /// error, so the caller degrades gracefully and skips the cap rather
  /// than clamping against a bogus floor.
  Future<int?> firstUidSince(String folderName, DateTime since) async {
    if (_imapClient == null) {
      _logger.e('[IMAP] firstUidSince called but _imapClient is NULL');
      return null;
    }
    try {
      await _selectMailbox(folderName);
      final searchCriteria = 'SINCE ${_formatImapDate(since)}';
      _logger.i('[IMAP] firstUidSince: UID SEARCH criteria="$searchCriteria" in "$folderName"');
      final searchResult = await _uidSearch(
        searchCriteria: searchCriteria,
      );
      final seq = searchResult.matchingSequence;
      if (seq == null || seq.isEmpty) {
        _logger.i('[IMAP] firstUidSince: no messages since $since in $folderName');
        return null;
      }
      int? minUid;
      for (final id in seq.toList()) {
        if (minUid == null || id < minUid) minUid = id;
      }
      _logger.i('[IMAP] firstUidSince: $folderName floor UID=$minUid (since=$since)');
      return minUid;
    } catch (e) {
      _logger.e('[IMAP] firstUidSince ERROR for $folderName: $e');
      // 7.7.1 Q2: a session failure is not "no floor".
      if (isSessionFatal(e)) rethrow;
      return null;
    }
  }

  /// F91 (Sprint 39): find messages in [folderName] whose RFC 5322
  /// `Message-ID` header equals [messageId].
  ///
  /// Implements post-safe-sender-move source-folder dedup for AOL's
  /// copy-not-move behavior (see SpamFilterPlatform.searchByMessageId).
  ///
  /// IMAP `SEARCH HEADER` quoting (RFC 3501 section 6.4.4): the header field
  /// name and the substring are both IMAP strings. We quote both as IMAP
  /// quoted-strings. The value [messageId] is expected to include the angle
  /// brackets (for example `<abc@host>`). Any embedded double quotes or
  /// backslashes are escaped per RFC 3501 quoted-string rules so a malformed
  /// Message-ID cannot break out of the quoted string. Matching is
  /// case-insensitive per RFC 3501 (`SEARCH HEADER` does a case-insensitive
  /// substring match on the header value).
  ///
  /// Returns the matching messages (empty when none). Returns empty on a
  /// search error rather than throwing, so the caller's dedup step degrades
  /// to a no-op instead of failing the scan -- EXCEPT a session failure
  /// ([isSessionFatal]: a sign-in refused at the reconnect this method may
  /// trigger), which is rethrown so the scan fails as a sign-in failure
  /// (Sprint 77 final review).
  @override
  Future<List<EmailMessage>> searchByMessageId(
    String folderName,
    String messageId,
  ) async {
    if (_imapClient == null) {
      _logger.e('[IMAP] searchByMessageId called but _imapClient is NULL');
      throw ConnectionException('Not connected - call loadCredentials first');
    }

    final trimmed = messageId.trim();
    if (trimmed.isEmpty) {
      _logger.w('[IMAP] searchByMessageId: empty messageId, skipping');
      return const [];
    }

    try {
      await _checkAndReconnect();
      await _selectMailbox(folderName);

      // Escape per RFC 3501 quoted-string: backslash and double quote.
      final escaped = trimmed.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
      final searchCriteria = 'HEADER "Message-ID" "$escaped"';
      _logger.i('[IMAP] searchByMessageId: UID SEARCH $searchCriteria in "$folderName"');

      final searchResult = await _uidSearch(
        searchCriteria: searchCriteria,
      );
      _operationCount++;

      final sequence = searchResult.matchingSequence;
      if (sequence == null || sequence.isEmpty) {
        _logger.i('[IMAP] searchByMessageId: no match in "$folderName"');
        return const [];
      }

      _logger.i('[IMAP] searchByMessageId: ${sequence.length} match(es) in "$folderName"');
      // F223: `return await`, not a bare `return`. Without the await this try
      // block exits before the fetch completes, so the catch below -- which
      // exists to degrade dedup to a no-op rather than break the scan -- never
      // sees a fetch failure.
      return await _fetchMessageDetails(sequence, folderName);
    } catch (e, st) {
      _logger.e('[IMAP] searchByMessageId ERROR in "$folderName": $e\n$st');
      // Sprint 77 final review: the reconnect above can be refused (a changed
      // password). That is not a search error; no later search can succeed.
      if (isSessionFatal(e)) rethrow;
      // Degrade to no-op: a search error must never break the scan.
      return const [];
    }
  }

  @override
  Future<List<EvaluationResult>> applyRules({
    required List<EmailMessage> messages,
    required Map<String, Pattern> compiledRegex,
  }) async {
    // IMAP does not support server-side regex filtering,
    // so we use the client-side RuleEvaluator
    _logger.i('Applying rules to ${messages.length} messages (client-side)');

    final results = <EvaluationResult>[];

    for (final _ in messages) {
      // Note: This is a simplified version. In production, you would:
      // 1. Load the actual rule sets from YAML
      // 2. Use the PatternCompiler to create regex patterns
      // 3. Pass those to the RuleEvaluator
      // For now, this demonstrates the interface

      // Placeholder - actual implementation would use RuleEvaluator.evaluate()
      results.add(EvaluationResult.noMatch());
    }

    return results;
  }

  @override
  Future<void> moveToFolder({
    required EmailMessage message,
    required String targetFolder,
  }) async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected');
    }

    try {
      // [ISSUE #145] Proactive reconnect before operation if threshold reached
      await _checkAndReconnect();

      // Ensure we are in the correct mailbox
      if (_currentMailbox != message.folderName) {
        await _selectMailbox(message.folderName);
      }

      final messageUid = parseImapUid(message.id,
          folderName: message.folderName, context: 'IMAP/moveToFolder');
      if (messageUid == null) {
        throw ActionException(
          'Invalid message UID: ${message.id}',
          FilterAction.moveToFolder,
        );
      }

      // [ISSUE #145] Use UID-based sequence and UID MOVE command
      final sequence = MessageSequence.fromId(messageUid, isUid: true);

      _logger.i('[IMAP] UID MOVE message ${message.id} to $targetFolder (op #$_operationCount)');
      await _uidMove(
        sequence,
        targetMailboxPath: targetFolder,
      );
      _operationCount++;
    } catch (e) {
      _logger.e('[IMAP] Failed to move message ${message.id} to $targetFolder: $e');
      // Sprint 77 final review: a refused reconnect keeps its meaning.
      if (isSessionFatal(e)) rethrow;
      throw ActionException('Move to folder failed', FilterAction.moveToFolder, e);
    }
  }

  /// [ISSUE #138] Mark message as read using IMAP UID STORE command
  @override
  Future<void> markAsRead({
    required EmailMessage message,
  }) async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected');
    }

    try {
      // [ISSUE #145] Proactive reconnect before operation if threshold reached
      await _checkAndReconnect();

      // Ensure we are in the correct mailbox
      if (_currentMailbox != message.folderName) {
        await _selectMailbox(message.folderName);
      }

      final messageUid = parseImapUid(message.id,
          folderName: message.folderName, context: 'IMAP/markAsRead');
      if (messageUid == null) {
        throw ActionException(
          'Invalid message UID: ${message.id}',
          FilterAction.markAsRead,
        );
      }

      // [ISSUE #145] Use UID-based sequence and UID STORE command
      final sequence = MessageSequence.fromId(messageUid, isUid: true);

      _logger.i('[IMAP] UID STORE +Seen on message ${message.id} (op #$_operationCount)');
      await _uidStore(
        sequence,
        [MessageFlags.seen],
        action: StoreAction.add,
      );
      _operationCount++;
    } catch (e) {
      _logger.e('[IMAP] Failed to mark message ${message.id} as read: $e');
      // Sprint 77 final review: a refused reconnect keeps its meaning.
      if (isSessionFatal(e)) rethrow;
      throw ActionException('Mark as read failed', FilterAction.markAsRead, e);
    }
  }

  /// [ISSUE #138] Apply IMAP keyword flag with rule name (if server supports it)
  @override
  Future<void> applyFlag({
    required EmailMessage message,
    required String flagName,
  }) async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected');
    }

    try {
      // Ensure we are in the correct mailbox
      if (_currentMailbox != message.folderName) {
        await _selectMailbox(message.folderName);
      }

      final messageUid = parseImapUid(message.id,
          folderName: message.folderName, context: 'IMAP/applyFlag');
      if (messageUid == null) {
        throw ActionException(
          'Invalid message UID: ${message.id}',
          FilterAction.markAsRead, // Reuse markAsRead for now
        );
      }

      // [ISSUE #145] Use UID-based sequence and UID STORE command
      final sequence = MessageSequence.fromId(messageUid, isUid: true);

      // Sanitize flag name for IMAP keyword (no spaces, max 30 chars)
      final sanitized = _sanitizeFlagName(flagName);
      final keyword = 'SpamFilter-$sanitized';

      _logger.i('[IMAP] UID STORE +keyword "$keyword" on message ${message.id} (op #$_operationCount)');
      try {
        await _uidStore(
          sequence,
          [keyword],
          action: StoreAction.add,
          silent: false,
        );
        _operationCount++;
        _logger.i('Successfully applied keyword: $keyword');
      } catch (e) {
        // 7.7.1 Q2: a session failure is not "keywords unsupported".
        if (isSessionFatal(e)) rethrow;
        // Server may not support custom keywords - log warning but continue
        _logger.w('Failed to apply keyword (server may not support custom keywords): $e');
        // Do not throw - flagging is enhancement, not critical
      }
    } catch (e) {
      if (isSessionFatal(e)) rethrow;
      _logger.e('Error applying IMAP keyword: $e');
      // Do not throw - flagging is enhancement, not critical
    }
  }

  /// Sanitize rule name for IMAP keyword (alphanumeric, hyphens, underscores only, max 30 chars)
  String _sanitizeFlagName(String name) {
    // Replace spaces and special chars with underscores
    String sanitized = name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    // Truncate to 30 chars
    if (sanitized.length > 30) {
      sanitized = sanitized.substring(0, 30);
    }
    return sanitized;
  }

  @override
  Future<void> takeAction({
    required EmailMessage message,
    required FilterAction action,
  }) async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected');
    }

    try {
      // [ISSUE #145] Proactive reconnect before operation if threshold reached
      await _checkAndReconnect();

      // Ensure we are in the correct mailbox
      if (_currentMailbox != message.folderName) {
        await _selectMailbox(message.folderName);
      }

      final messageUid = parseImapUid(message.id,
          folderName: message.folderName, context: 'IMAP/takeAction');
      if (messageUid == null) {
        throw ActionException(
          'Invalid message UID: ${message.id}',
          action,
        );
      }

      // [ISSUE #145] Use UID-based sequence for all operations
      final sequence = MessageSequence.fromId(messageUid, isUid: true);

      switch (action) {
        case FilterAction.delete:
          // Move to configured folder instead of permanent delete
          // This allows recovery if spam filter makes a mistake
          final targetFolder = _deletedRuleFolder ?? 'Trash';
          _logger.i('[IMAP] UID MOVE message ${message.id} to $targetFolder (op #$_operationCount)');
          await _uidMove(
            sequence,
            targetMailboxPath: targetFolder,
          );
          _operationCount++;
          break;

        case FilterAction.moveToJunk:
          _logger.i('[IMAP] UID MOVE message ${message.id} to Junk (op #$_operationCount)');
          await _uidMove(
            sequence,
            targetMailboxPath: 'Junk',
          );
          _operationCount++;
          break;

        case FilterAction.moveToFolder:
          // Requires additional parameter for target folder
          // For now, default to Junk
          _logger.i('[IMAP] UID MOVE message ${message.id} to Junk (default) (op #$_operationCount)');
          await _uidMove(
            sequence,
            targetMailboxPath: 'Junk',
          );
          _operationCount++;
          break;

        case FilterAction.markAsRead:
          _logger.i('[IMAP] UID STORE +Seen on message ${message.id} (op #$_operationCount)');
          await _uidStore(
            sequence,
            [MessageFlags.seen],
            action: StoreAction.add,
          );
          _operationCount++;
          break;

        case FilterAction.markAsSpam:
          // Some servers support custom flags
          _logger.i('[IMAP] UID STORE +Junk on message ${message.id} (op #$_operationCount)');
          await _uidStore(
            sequence,
            [r'$Junk'],
            action: StoreAction.add,
          );
          _operationCount++;
          break;
      }
    } catch (e) {
      _logger.e('[IMAP] Failed to perform action $action on message ${message.id}: $e');
      // Sprint 77 final review: a refused reconnect keeps its meaning.
      if (isSessionFatal(e)) rethrow;
      throw ActionException('Action failed', action, e);
    }
  }

  // --- Batch Operation Overrides (Issue #144) ---
  // Use IMAP UID sequence sets for batch operations.
  // A single UID STORE/MOVE command with multiple UIDs is far more efficient
  // than individual commands per message.

  @override
  Future<BatchActionResult> markAsReadBatch(List<EmailMessage> messages) async {
    // F212 (Sprint 70): an EMPTY batch is success (nothing was asked for), but
    // a MISSING CLIENT is a failure -- two different conditions that used to
    // share one `allSuccess` return.
    //
    // **The defect that return caused.** With `_imapClient == null` this
    // adapter reported every message as SUCCEEDED without touching the
    // mailbox. The re-process path in `results_display_screen.dart` then
    // showed a green "Re-processed N emails" while nothing had moved. Nobody
    // filed that as a bug because it looks exactly like success -- it surfaced
    // only because GmailApiAdapter answers the SAME condition with
    // `allFailed`, so the identical code path failed loudly on Gmail (Harold's
    // 6-of-6, 8-of-8) and lied quietly on AOL.
    //
    // ADR-0042: this aligns IMAP with Gmail rather than the reverse. Gmail was
    // never the broken adapter; it was the one telling the truth.
    //
    // All FOUR batch methods carried this guard. Fixing only the two the bug
    // report named would have left the same lie in the other two.
    if (messages.isEmpty) {
      return BatchActionResult.allSuccess(const []);
    }
    if (_imapClient == null) {
      _logger.e('[IMAP] markAsReadBatch FAILED: not connected '
          '(${messages.length} message(s) not marked read)');
      return BatchActionResult.allFailed(
        messages.map((m) => m.id).toList(),
        'Not connected. Call loadCredentials() first.',
      );
    }

    await _checkAndReconnect();

    // Group messages by folder (IMAP requires selecting mailbox first)
    final byFolder = _groupByFolder(messages);
    final succeeded = <String>[];
    final failed = <String, String>{};

    for (final entry in byFolder.entries) {
      // F302: decided BEFORE the try, as in moveToFolderBatch, so a message
      // with no valid UID is in [failed] even when the SELECT throws.
      final usable =
          _usableForUidBatch(entry.value, failed, 'IMAP/markAsReadBatch');
      try {
        await _selectMailbox(entry.key);
        final uids = _parseUids(usable);
        if (uids.isEmpty) continue;

        final sequence = MessageSequence.fromIds(uids, isUid: true);
        _logger.i('[IMAP] BATCH UID STORE +Seen on ${uids.length} messages (op #$_operationCount)');
        await _uidStore(
          sequence,
          [MessageFlags.seen],
          action: StoreAction.add,
        );
        _operationCount++;
        succeeded.addAll(usable.map((m) => m.id));
      } catch (e) {
        _logger.e('[IMAP] Batch markAsRead failed for folder ${entry.key}: $e');
        // 7.7.1 Q2: no per-message fallback can work without a session.
        if (isSessionFatal(e)) rethrow;
        // Fall back to single-message processing for this folder. Only the
        // usable messages: a no-UID message already has its reason
        // (7.7.1 silent-failure L-1).
        for (final message in usable) {
          try {
            await markAsRead(message: message);
            succeeded.add(message.id);
          } catch (e2) {
            // Sprint 77 final review: markAsRead may reconnect; a refused
            // sign-in there is the session's failure, not this message's.
            if (isSessionFatal(e2)) rethrow;
            failed[message.id] = e2.toString();
          }
        }
      }
    }

    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  @override
  Future<BatchActionResult> applyFlagBatch(
    List<EmailMessage> messages,
    String flagName,
  ) async {
    // F212 (Sprint 70): an EMPTY batch is success (nothing was asked for), but
    // a MISSING CLIENT is a failure -- two different conditions that used to
    // share one `allSuccess` return.
    //
    // **The defect that return caused.** With `_imapClient == null` this
    // adapter reported every message as SUCCEEDED without touching the
    // mailbox. The re-process path in `results_display_screen.dart` then
    // showed a green "Re-processed N emails" while nothing had moved. Nobody
    // filed that as a bug because it looks exactly like success -- it surfaced
    // only because GmailApiAdapter answers the SAME condition with
    // `allFailed`, so the identical code path failed loudly on Gmail (Harold's
    // 6-of-6, 8-of-8) and lied quietly on AOL.
    //
    // ADR-0042: this aligns IMAP with Gmail rather than the reverse. Gmail was
    // never the broken adapter; it was the one telling the truth.
    //
    // All FOUR batch methods carried this guard. Fixing only the two the bug
    // report named would have left the same lie in the other two.
    if (messages.isEmpty) {
      return BatchActionResult.allSuccess(const []);
    }
    if (_imapClient == null) {
      _logger.e('[IMAP] applyFlagBatch FAILED: not connected '
          '(${messages.length} message(s) not flagged)');
      return BatchActionResult.allFailed(
        messages.map((m) => m.id).toList(),
        'Not connected. Call loadCredentials() first.',
      );
    }

    final sanitized = _sanitizeFlagName(flagName);
    final keyword = 'SpamFilter-$sanitized';
    final byFolder = _groupByFolder(messages);
    final succeeded = <String>[];
    final failed = <String, String>{};

    for (final entry in byFolder.entries) {
      // F302: decided BEFORE the try (F-PRECHECK, Sprint 81). Inside it, a
      // SELECT that threw left a no-UID message in neither list: the catch
      // below leaves those out of [succeeded] on the assumption they are
      // already in [failed].
      final usable =
          _usableForUidBatch(entry.value, failed, 'IMAP/applyFlagBatch');
      try {
        await _selectMailbox(entry.key);
        final uids = _parseUids(usable);
        if (uids.isEmpty) continue;

        final sequence = MessageSequence.fromIds(uids, isUid: true);
        _logger.i('[IMAP] BATCH UID STORE +keyword "$keyword" on ${uids.length} messages (op #$_operationCount)');
        await _uidStore(
          sequence,
          [keyword],
          action: StoreAction.add,
          silent: false,
        );
        _operationCount++;
        succeeded.addAll(usable.map((m) => m.id));
      } catch (e) {
        // 7.7.1 Q2: a session failure must not be reported as flagged.
        if (isSessionFatal(e)) rethrow;
        // Server may not support custom keywords — log warning but do not fail the batch
        // AOL and some other IMAP servers do not support custom keywords (no \* in PERMANENTFLAGS)
        _logger.w('[IMAP] Batch applyFlag failed for folder ${entry.key} (server may not support custom keywords): $e');
        // F302: a message with no valid UID was never flagged and is already
        // in [failed]; it must not also be reported as succeeded.
        succeeded.addAll(entry.value
            .where((m) => !isNoValidImapUid(m.id))
            .map((m) => m.id));
      }
    }

    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  @override
  Future<BatchActionResult> moveToFolderBatch(
    List<EmailMessage> messages,
    String targetFolder,
  ) async {
    _logger.i('[IMAP] moveToFolderBatch called: ${messages.length} messages to "$targetFolder"');
    // F212 (Sprint 70): an EMPTY batch is success (nothing was asked for), but
    // a MISSING CLIENT is a failure -- two different conditions that used to
    // share one `allSuccess` return.
    //
    // **The defect that return caused.** With `_imapClient == null` this
    // adapter reported every message as SUCCEEDED without touching the
    // mailbox. The re-process path in `results_display_screen.dart` then
    // showed a green "Re-processed N emails" while nothing had moved. Nobody
    // filed that as a bug because it looks exactly like success -- it surfaced
    // only because GmailApiAdapter answers the SAME condition with
    // `allFailed`, so the identical code path failed loudly on Gmail (Harold's
    // 6-of-6, 8-of-8) and lied quietly on AOL.
    //
    // ADR-0042: this aligns IMAP with Gmail rather than the reverse. Gmail was
    // never the broken adapter; it was the one telling the truth.
    //
    // All FOUR batch methods carried this guard. Fixing only the two the bug
    // report named would have left the same lie in the other two.
    if (messages.isEmpty) {
      return BatchActionResult.allSuccess(const []);
    }
    if (_imapClient == null) {
      _logger.e('[IMAP] moveToFolderBatch FAILED: not connected '
          '(${messages.length} message(s) not moved)');
      return BatchActionResult.allFailed(
        messages.map((m) => m.id).toList(),
        'Not connected. Call loadCredentials() first.',
      );
    }

    await _checkAndReconnect();

    final byFolder = _groupByFolder(messages);
    final succeeded = <String>[];
    final failed = <String, String>{};

    for (final entry in byFolder.entries) {
      // F302: a message with no valid UID is failed here, by name, and never
      // reaches the UID MOVE (which would otherwise report it moved).
      final usable =
          _usableForUidBatch(entry.value, failed, 'IMAP/moveToFolderBatch');
      final uids = _parseUids(usable);
      if (uids.isEmpty) {
        _logger.w('[IMAP] moveToFolderBatch: no valid UIDs parsed for "${entry.key}", skipping');
        // F233: this `continue` produces "0 succeeded / N failed" with a
        // perfectly healthy connection -- the exact shape observed in F232 --
        // and left no trace. It does now.
        unawaited(DiagnosticLogger.failure(
          context: 'IMAP/moveToFolderBatch',
          kind: DiagnosticLogger.kindSkipped,
          reason: 'no valid UIDs parsed for folder "${entry.key}"; folder '
              'skipped without an exception',
          attempted: entry.value.length,
          failed: entry.value.length,
        ));
        continue;
      }

      // [BUG-S40-1] Chunk + verify + loop-until-empty. A single large UID MOVE
      // against AOL/Yahoo silently moves only a subset (RFC 9738 MESSAGELIMIT),
      // so we move in small chunks, verify each chunk left the source folder,
      // and repeat over any survivors for up to _moveMaxPasses passes.
      final survivingUids = await _moveFolderChunkedWithRetry(
        sourceFolder: entry.key,
        uids: uids,
        targetFolder: targetFolder,
      );

      partitionByMoveSurvival(
        messages: usable,
        survivingUids: survivingUids,
        sourceFolder: entry.key,
        targetFolder: targetFolder,
        onSucceeded: succeeded.add,
        onFailed: (id, reason) => failed[id] = reason,
      );
    }

    _logger.i('[IMAP] moveToFolderBatch result: ${succeeded.length} succeeded, ${failed.length} failed');
    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  /// [BUG-S40-1] Move [uids] out of [sourceFolder] into [targetFolder]
  /// reliably against servers that perform partial UID MOVE (AOL/Yahoo).
  ///
  /// Strategy: split the UID set into [_moveChunkSize] chunks; for each chunk
  /// issue a UID MOVE, pause [_moveChunkDelay], then verify which of that
  /// chunk's UIDs actually left the source folder. UIDs that remain are carried
  /// into the next pass. The folder is swept up to [_moveMaxPasses] times until
  /// no targeted UIDs remain. Returns the UIDs that STILL remain after all
  /// passes (genuine failures). A per-chunk MOVE exception is logged but does
  /// NOT abort the batch (except a session failure, [isSessionFatal], which
  /// is rethrown): the same post-move verification re-checks that chunk's
  /// UIDs regardless, so any that did not move are simply carried into the next
  /// pass's survivor set and retried. One failing chunk therefore cannot poison
  /// the rest of the batch.
  ///
  /// This is bounded and deterministic: each pass either reduces the survivor
  /// set or the loop exits, so the historical "reappears on every scan" delete
  /// loop is resolved within a single scan instead of across many.
  Future<List<int>> _moveFolderChunkedWithRetry({
    required String sourceFolder,
    required List<int> uids,
    required String targetFolder,
  }) async {
    var remaining = List<int>.from(uids);

    for (var pass = 1; pass <= _moveMaxPasses && remaining.isNotEmpty; pass++) {
      _logger.i(
        '[IMAP] move pass $pass/$_moveMaxPasses: ${remaining.length} UIDs from '
        '"$sourceFolder" -> "$targetFolder" (chunk=$_moveChunkSize)',
      );
      final stillRemaining = <int>[];

      for (final chunk in chunkUids(remaining, _moveChunkSize)) {
        try {
          await _checkAndReconnect();
          await _selectMailbox(sourceFolder);
          _logger.i(
            '[IMAP] UID MOVE chunk ${chunk.length} UIDs from "$sourceFolder" '
            '-> "$targetFolder" (pass $pass, op #$_operationCount)',
          );
          await _uidMove(
            MessageSequence.fromIds(chunk, isUid: true),
            targetMailboxPath: targetFolder,
          );
          _operationCount++;
        } catch (e) {
          // Sprint 77 final review: the reconnect above can be REFUSED (a
          // changed password, a changed certificate). That is the session's
          // failure, not this chunk's: no later chunk can succeed, and
          // continuing turned a sign-in failure into "completed with move
          // failures". Rethrown so the scan fails as what it is.
          if (isSessionFatal(e)) rethrow;
          // A chunk-level MOVE failure must not abort the whole batch.
          // Verification below re-checks the chunk regardless, so a transient
          // failure here simply leaves the chunk's UIDs in the survivor set to
          // be retried on the next pass.
          _logger.w(
            '[IMAP] UID MOVE chunk failed (pass $pass) for "$sourceFolder": $e; '
            'chunk will be re-verified and retried',
          );
        }

        // Pace requests to stay under AOL/Yahoo command-rate limits.
        await Future<void>.delayed(_moveChunkDelay);

        // Verify which of this chunk's UIDs actually left the source folder.
        final survivors = await _uidsStillPresent(sourceFolder, chunk);
        if (survivors.isNotEmpty) {
          _logger.w(
            '[IMAP] move pass $pass: ${survivors.length}/${chunk.length} UIDs '
            'still in "$sourceFolder" after chunk MOVE',
          );
          stillRemaining.addAll(survivors);
        }
      }

      if (stillRemaining.length == remaining.length) {
        // No forward progress this pass: the server is refusing these UIDs.
        // Stop early rather than spin through the remaining passes.
        _logger.e(
          '[IMAP] move pass $pass made no progress (${stillRemaining.length} '
          'UIDs unmovable from "$sourceFolder"); aborting further passes',
        );
        return stillRemaining;
      }
      remaining = stillRemaining;
    }

    if (remaining.isEmpty) {
      _logger.i('[IMAP] all UIDs successfully moved out of "$sourceFolder"');
    } else {
      _logger.e(
        '[IMAP] ${remaining.length} UIDs still in "$sourceFolder" after '
        '$_moveMaxPasses passes (recorded as failures)',
      );
    }
    return remaining;
  }

  @override
  Future<BatchActionResult> takeActionBatch(
    List<EmailMessage> messages,
    FilterAction action,
  ) async {
    // F212 (Sprint 70): an EMPTY batch is success (nothing was asked for), but
    // a MISSING CLIENT is a failure -- two different conditions that used to
    // share one `allSuccess` return.
    //
    // **The defect that return caused.** With `_imapClient == null` this
    // adapter reported every message as SUCCEEDED without touching the
    // mailbox. The re-process path in `results_display_screen.dart` then
    // showed a green "Re-processed N emails" while nothing had moved. Nobody
    // filed that as a bug because it looks exactly like success -- it surfaced
    // only because GmailApiAdapter answers the SAME condition with
    // `allFailed`, so the identical code path failed loudly on Gmail (Harold's
    // 6-of-6, 8-of-8) and lied quietly on AOL.
    //
    // ADR-0042: this aligns IMAP with Gmail rather than the reverse. Gmail was
    // never the broken adapter; it was the one telling the truth.
    //
    // All FOUR batch methods carried this guard. Fixing only the two the bug
    // report named would have left the same lie in the other two.
    if (messages.isEmpty) {
      return BatchActionResult.allSuccess(const []);
    }
    if (_imapClient == null) {
      _logger.e('[IMAP] takeActionBatch FAILED: not connected '
          '(${messages.length} message(s) not actioned)');
      // F233 (Sprint 72): to a FILE, not just the console. This exact line is
      // one of the two shapes F232 could not tell apart -- "never connected"
      // versus "connected, server refused" -- because neither was written
      // anywhere an installed build could produce.
      unawaited(DiagnosticLogger.failure(
        context: 'IMAP/takeActionBatch',
        kind: DiagnosticLogger.kindNotConnected,
        reason: 'adapter has no live client; loadCredentials() not called or '
            'the connection was torn down',
        attempted: messages.length,
        failed: messages.length,
      ));
      return BatchActionResult.allFailed(
        messages.map((m) => m.id).toList(),
        'Not connected. Call loadCredentials() first.',
      );
    }

    // Route to specific batch method based on action type
    switch (action) {
      case FilterAction.delete:
        final targetFolder = _deletedRuleFolder ?? 'Trash';
        return moveToFolderBatch(messages, targetFolder);
      case FilterAction.moveToJunk:
      case FilterAction.moveToFolder:
        return moveToFolderBatch(messages, 'Junk');
      case FilterAction.markAsRead:
        return markAsReadBatch(messages);
      case FilterAction.markAsSpam:
        // Batch store $Junk flag
        await _checkAndReconnect();
        final byFolder = _groupByFolder(messages);
        final succeeded = <String>[];
        final failed = <String, String>{};
        for (final entry in byFolder.entries) {
          // F302: decided BEFORE the try, as in moveToFolderBatch.
          final usable =
              _usableForUidBatch(entry.value, failed, 'IMAP/takeActionBatch');
          try {
            await _selectMailbox(entry.key);
            final uids = _parseUids(usable);
            if (uids.isEmpty) continue;
            final sequence = MessageSequence.fromIds(uids, isUid: true);
            await _uidStore(
              sequence,
              [r'$Junk'],
              action: StoreAction.add,
            );
            _operationCount++;
            succeeded.addAll(usable.map((m) => m.id));
          } catch (e) {
            // 7.7.1 Q2: the session is gone; later folders cannot succeed.
            if (isSessionFatal(e)) rethrow;
            // Only the usable messages: a no-UID message keeps its own reason
            // (7.7.1 silent-failure L-1).
            for (final message in usable) {
              failed[message.id] = e.toString();
            }
          }
        }
        return BatchActionResult(succeededIds: succeeded, failedIds: failed);
    }
  }

  /// Group messages by folder name for batch operations
  Map<String, List<EmailMessage>> _groupByFolder(List<EmailMessage> messages) {
    final grouped = <String, List<EmailMessage>>{};
    for (final message in messages) {
      grouped.putIfAbsent(message.folderName, () => []).add(message);
    }
    return grouped;
  }

  /// F302: the reason recorded for a message that has no valid IMAP UID.
  static const String noValidUidReason =
      'the server sent no UID for this message, so no UID action was run on it';

  /// F302: the messages of [messages] that have a valid UID. Each one without
  /// one is written to [failed] under its id (with [noValidUidReason]) and to
  /// the diagnostic log (naming the folder), so a batch never reports it done.
  List<EmailMessage> _usableForUidBatch(
    List<EmailMessage> messages,
    Map<String, String> failed,
    String context,
  ) {
    final usable = <EmailMessage>[];
    var noUid = 0;
    for (final message in messages) {
      if (hasValidImapUid(message.id,
          folderName: message.folderName, context: context)) {
        usable.add(message);
      } else {
        noUid++;
      }
    }
    // Every no-UID message shares the one marker id, so they share one
    // `failed` entry; its text carries the count, or a log reading
    // `failed.length` would count k messages as one (7.7.1 silent-failure
    // L-2).
    if (noUid > 0) {
      failed[kNoValidImapUid] =
          noUid == 1 ? noValidUidReason : '$noValidUidReason ($noUid messages)';
    }
    return usable;
  }

  /// Parse UIDs from message IDs, skipping invalid ones
  List<int> _parseUids(List<EmailMessage> messages) {
    final uids = <int>[];
    for (final message in messages) {
      final uid = parseImapUid(message.id,
          folderName: message.folderName, context: 'IMAP/_parseUids');
      if (uid != null) {
        uids.add(uid);
      } else if (isNoValidImapUid(message.id)) {
        // Already logged by parseImapUid (names the folder).
      } else {
        _logger.w('[IMAP] Invalid message UID: ${message.id}');
        // F233: a dropped UID silently shrinks the batch. Sprint 71 spent real
        // time on the hypothesis that this was firing; it was not (every id in
        // the device CSVs parsed), but the next reader should be able to CHECK
        // rather than theorise.
        unawaited(DiagnosticLogger.log(
          kind: DiagnosticLogger.kindSkipped,
          context: 'IMAP/_parseUids',
          detail: 'id is not an integer UID, message dropped from batch: '
              '"${message.id}"',
        ));
      }
    }
    return uids;
  }

  /// [BUG-S40-1] Split [uids] into consecutive chunks of at most [chunkSize].
  ///
  /// Pure helper extracted so the chunk boundaries (the off-by-one-prone part
  /// of the bulk-move loop) can be unit tested. Order is preserved and no UID
  /// is dropped or duplicated. A non-positive [chunkSize] yields a single chunk
  /// containing all UIDs (defensive; callers always pass a positive constant).
  static List<List<int>> chunkUids(List<int> uids, int chunkSize) {
    if (uids.isEmpty) return const [];
    if (chunkSize <= 0) return [List<int>.from(uids)];
    final chunks = <List<int>>[];
    for (var i = 0; i < uids.length; i += chunkSize) {
      final end = (i + chunkSize < uids.length) ? i + chunkSize : uids.length;
      chunks.add(uids.sublist(i, end));
    }
    return chunks;
  }

  /// [BUG-S40-1] Partition a moved batch into succeeded / failed based on which
  /// UIDs actually left the source folder.
  ///
  /// A message is a SUCCESS only if its UID is NOT in [survivingUids] (the set
  /// the server still reports in [sourceFolder] after the move + retry). A
  /// message whose UID survived is a real FAILURE -- the server acknowledged
  /// the move but did not perform it. Originally observed on AOL and
  /// documented as AOL-specific; confirmed on Gmail-IMAP too (F146, Sprint
  /// 55), so this is provider-agnostic IMAP server behavior, not an AOL-only
  /// quirk. A message with an unparseable UID is treated as a success (it
  /// could not have been part of the UID-keyed survivor set, and the legacy
  /// behavior counted it as moved).
  ///
  /// Pure and side-effect-free apart from the two callbacks, so it can be unit
  /// tested without an IMAP client.
  static void partitionByMoveSurvival({
    required List<EmailMessage> messages,
    required List<int> survivingUids,
    required String sourceFolder,
    required String targetFolder,
    required void Function(String id) onSucceeded,
    required void Function(String id, String reason) onFailed,
  }) {
    final survivorSet = survivingUids.toSet();
    for (final message in messages) {
      // F302: a message with no valid UID was never in the UID MOVE, so it
      // cannot be reported moved. (Any OTHER unparseable id keeps the legacy
      // "treated as success" behavior below; changing that is a separate
      // decision.)
      if (isNoValidImapUid(message.id)) {
        onFailed(message.id, noValidUidReason);
        continue;
      }
      final uid = parseImapUid(message.id,
          folderName: sourceFolder, context: 'IMAP/partitionByMoveSurvival');
      if (uid != null && survivorSet.contains(uid)) {
        onFailed(
          message.id,
          'Server acknowledged move to "$targetFolder" but message remained '
          'in "$sourceFolder" after retry (server acknowledged the move '
          'without performing it)',
        );
      } else {
        onSucceeded(message.id);
      }
    }
  }

  /// [BUG-S40-1] Return the subset of [candidateUids] that are STILL present in
  /// [folderName], used to verify a UID MOVE actually removed messages from the
  /// source folder (AOL acknowledges moves it does not perform).
  ///
  /// Selects [folderName] and issues a single `UID SEARCH UID <set>`. The
  /// intersection of the requested UIDs and the server's match set is what
  /// remains. On any error the candidates are treated as "still present" (the
  /// conservative choice: a failed verification must not be reported as a
  /// successful move).
  Future<List<int>> _uidsStillPresent(
    String folderName,
    List<int> candidateUids,
  ) async {
    if (candidateUids.isEmpty) {
      return const [];
    }
    if (_imapClient == null) {
      // Sprint 77 final review: with no client nothing can be verified, so
      // every candidate is UNVERIFIED (still present), exactly as a failed
      // search below. This used to return "none present", which reads as
      // "all moved" -- reachable once a failed sign-in clears the client.
      return List<int>.from(candidateUids);
    }
    try {
      await _selectMailbox(folderName);
      // Build an explicit UID set (e.g. "143312,143313,143315") rather than
      // relying on MessageSequence.toString() formatting inside the criterion.
      final uidSet = candidateUids.join(',');
      final searchResult = await _uidSearch(
        searchCriteria: 'UID $uidSet',
      );
      _operationCount++;
      final matched = searchResult.matchingSequence;
      if (matched == null || matched.isEmpty) {
        return const [];
      }
      final present = matched.toList().toSet();
      return candidateUids.where(present.contains).toList();
    } catch (e) {
      _logger.w(
        '[IMAP] _uidsStillPresent: verification search failed in '
        '"$folderName": $e; treating ${candidateUids.length} UIDs as unverified '
        '(still present)',
      );
      return List<int>.from(candidateUids);
    }
  }

  @override
  Future<List<FolderInfo>> listFolders() async {
    if (_imapClient == null) {
      throw ConnectionException('Not connected');
    }

    try {
      _logger.i('Listing mailboxes');
      // Use recursive: true to include child mailboxes like [Gmail]/Trash
      final allMailboxes = await _endSessionOnTimeout(
          'LIST', (client) => client.listMailboxes(recursive: true));

      // Filter out non-selectable parent folders (e.g., [Gmail] virtual container)
      final mailboxes = allMailboxes.where((m) => !m.isNotSelectable).toList();

      return mailboxes.map((mailbox) {
        // Use path as display name for clarity (e.g., [Gmail]/Trash instead of Trash)
        // but use leaf name for canonical folder detection
        final displayName = mailbox.path.isNotEmpty ? mailbox.path : mailbox.name;
        // enough_mail populates pathSeparator from the IMAP LIST response delimiter
        // field (second token after "LIST (flags)"), e.g. '/' or '.' or ':'.
        // This is the live server value, not a hardcoded default.
        final delimiter = mailbox.pathSeparator;
        return FolderInfo(
          id: mailbox.path,
          displayName: displayName,
          canonicalName: _getCanonicalFolder(mailbox.name),
          messageCount: mailbox.messagesExists,
          isWritable: true,
          hierarchyDelimiter: delimiter,
        );
      }).toList();
    } catch (e) {
      _logger.e('Failed to list folders: $e');
      if (isSessionFatal(e)) rethrow; // 7.7.1 Q2
      throw FetchException('Failed to list folders', e);
    }
  }

  @override
  Future<ConnectionStatus> testConnection() async {
    try {
      if (_credentials == null) {
        return ConnectionStatus.failure('No credentials provided');
      }

      await loadCredentials(_credentials!);

      // Get server capabilities
      final capabilities = _imapClient?.serverInfo.capabilities ?? [];

      return ConnectionStatus.success(
        serverInfo: {
          'host': _imapHost,
          'port': _imapPort,
          'encryption': _encryption.wireValue,
          'capabilities': capabilities.map((c) => c.name).toList(),
        },
      );
    } catch (e) {
      _logger.e('Connection test failed: $e');
      return ConnectionStatus.failure(e.toString());
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      if (_imapClient != null) {
        _logger.i('[IMAP] Disconnecting from $displayName (total ops: $_operationCount)');
        await _imapClient!.logout();
      }
    } catch (e) {
      _logger.w('Error during disconnect: $e');
    } finally {
      // M-8 (code review, Sprint 70): clear the client on EVERY path, not only
      // the clean one.
      //
      // These assignments used to sit inside the `try`, after `logout()`. A
      // logout on a TORN-DOWN socket throws -- which is precisely the F220
      // scenario -- so the catch swallowed it and left `_imapClient` pointing
      // at a dead client. The F212 batch guards test `_imapClient == null`, so
      // a dead-socket adapter sailed past them and failed deeper with whatever
      // the underlying client threw.
      //
      // That bounded the F212 fix to "never connected" when the failure mode
      // users actually hit is "connection died". Clearing here makes the guard
      // cover both.
      _imapClient = null;
      _currentMailbox = null;
      _operationCount = 0;
    }
  }

  // Private helper methods

  /// [ISSUE #145] Check operation count and proactively reconnect if threshold reached.
  /// This prevents IMAP server disconnects during long scan sessions (e.g., AOL
  /// disconnects after ~100 sequential operations). Reconnects transparently
  /// without losing the scan state since UIDs are persistent.
  /// SEC-22: count one refused sign-in for [credentials]' account. The ONE
  /// place a refusal is recorded, used by the first sign-in
  /// ([loadCredentials]) and by a mid-scan reconnect ([_checkAndReconnect]),
  /// so a password changed during a scan counts toward the lockout the same
  /// way (Sprint 77 final review). A database error inside the limiter is
  /// logged and swallowed so it never hides the sign-in failure itself.
  Future<void> _recordSignInFailure(Credentials credentials) async {
    try {
      await AuthRateLimiter(DatabaseHelper())
          .recordFailure('$platformId-${credentials.email}');
    } catch (limiterError) {
      _logger.w('Auth rate limiter write failed: $limiterError');
    }
    // R-4 (Sprint 83, F324): the same refusal also flags the account for
    // "Sign In Again", exactly as the Gmail adapter does for its sign-in. The
    // call sites are the ones that hold a REFUSED LOGIN
    // ([AuthenticationException]); a network error or a busy server never
    // reaches here.
    await _setSignInRequired(credentials, true);
  }

  /// R-4 (Sprint 83, F324): record whether this IMAP account needs the user to
  /// enter the password again. Reuses the Gmail flag
  /// (`SettingsStore.getGmailSignInRequired`, the one the account list reads),
  /// so there is ONE "needs sign-in" state. Best effort, like the Gmail
  /// adapter: a failed write must never replace the sign-in result. Skipped
  /// for an unsaved account (the setup form's Test Connection carries no
  /// `accountId`).
  Future<void> _setSignInRequired(Credentials credentials, bool required) async {
    final accountId = credentials.additionalParams?['accountId'];
    if (accountId == null || accountId.isEmpty) return;
    try {
      await SettingsStore().setGmailSignInRequired(accountId, required);
    } catch (e) {
      _logger.w('R-4: could not record the IMAP sign-in state: $e');
    }
  }

  Future<void> _checkAndReconnect() async {
    if (_operationCount < _reconnectThreshold) {
      return;
    }

    if (_credentials == null || _imapClient == null) {
      return;
    }

    _logger.i('[IMAP] Reconnect threshold reached ($_operationCount ops). Reconnecting...');

    final savedMailbox = _currentMailbox;

    try {
      // Graceful disconnect
      try {
        await _imapClient!.logout();
      } catch (e) {
        _logger.w('[IMAP] Error during reconnect logout: $e');
      }

      // Fresh connection
      // Same connect-and-login path as loadCredentials (F192): host, port,
      // encryption (including STARTTLS) and username cannot differ between
      // the first connection and a reconnect.
      await _connectAndLogin(_credentials!);

      _operationCount = 0;
      _currentMailbox = null;

      // Re-select the mailbox we were working in
      if (savedMailbox != null) {
        await _selectMailbox(savedMailbox);
      }

      _logger.i('[IMAP] Reconnected successfully. Resuming operations.');
    } catch (e) {
      _logger.e('[IMAP] Reconnect failed: $e');
      if (e is AuthenticationException && _credentials != null) {
        await _recordSignInFailure(_credentials!);
      }
      // SEC-8b: a named reason (certificate changed, STARTTLS refused) must
      // reach the scan's failure text, not become "check your internet"; a
      // refused login keeps its meaning (wrong or changed password). The same
      // predicate makes every catch above this one rethrow them too.
      if (isSessionFatal(e)) rethrow;
      // q26 (Sprint 87 improvement review SF M-1): a greeting stall keeps its
      // own sentence on the reconnect too. Still a ConnectionException and not
      // session-fatal, so every caller treats it like the wrapped one.
      if (e is ImapGreetingStallException) rethrow;
      throw ConnectionException('IMAP reconnect failed: ${e.toString()}', e);
    }
  }

  Future<void> _selectMailbox(String mailboxName) async {
    if (_currentMailbox == mailboxName) {
      _logger.d('[IMAP] _selectMailbox: Already in "$mailboxName", skipping');
      return; // Already selected
    }

    try {
      _logger.i('[IMAP] _selectMailbox: Selecting "$mailboxName" (was: "$_currentMailbox")');
      final mailbox = await _endSessionOnTimeout(
          'SELECT', (client) => client.selectMailboxByPath(mailboxName));
      _currentMailbox = mailboxName;
      _logger.i('[IMAP] _selectMailbox: Selected "$mailboxName" - messagesExists=${mailbox.messagesExists}, messagesRecent=${mailbox.messagesRecent}, uidValidity=${mailbox.uidValidity}');
    } catch (e) {
      _logger.e('[IMAP] _selectMailbox: FAILED to select "$mailboxName": $e');
      // 7.7.1 Q2: a timed-out SELECT ends the session; wrapping it would hide
      // that from every catch above.
      if (isSessionFatal(e)) rethrow;
      throw FetchException('Failed to select mailbox: $mailboxName', e);
    }
  }

  /// A log-safe description of a search result. Sprint 79 7.7.1 H-1: the log
  /// line used to interpolate the sequence itself, and enough_mail's
  /// `MessageSequence.toString` THROWS for an empty sequence ("no ID added to
  /// sequence"). The per-folder catch below swallowed that, so every empty
  /// folder "worked" by accident; once the catch rethrows, a log line must
  /// never be what fails a folder.
  static String _describeSequence(MessageSequence? s) {
    if (s == null) return 'no sequence';
    try {
      return s.isEmpty ? 'empty' : '${s.length} UIDs';
    } catch (_) {
      return 'unlistable sequence';
    }
  }

  /// Sprint 79 7.7.1 C-1: every UID SEARCH and UID FETCH goes through these
  /// two wrappers. enough_mail 2.1.7 does NOT apply the client's
  /// `defaultResponseTimeout` to `uidSearchMessages` or `uidFetchMessages`
  /// (`imap_client.dart:1669-1697`, `:1887-1900`: each takes its own
  /// `responseTimeout`, default null), so without this a server that stops
  /// answering mid-scan hangs the scan in SEARCH or FETCH -- the R-8 Fold
  /// case. A source gate in `imap_response_timeout_test.dart` fails on a
  /// direct call outside these wrappers.
  Future<SearchImapResult> _uidSearch({required String searchCriteria}) =>
      _endSessionOnTimeout(
        'UID SEARCH',
        (client) => client.uidSearchMessages(
          searchCriteria: searchCriteria,
          responseTimeout: kImapResponseTimeout,
        ),
      );

  Future<FetchImapResult> _uidFetch(
    MessageSequence sequence,
    String fetchContentDefinition,
  ) =>
      _endSessionOnTimeout(
        'UID FETCH',
        (client) => client.uidFetchMessages(
          sequence,
          fetchContentDefinition,
          responseTimeout: kImapResponseTimeout,
        ),
      );

  /// 7.7.1 Q2: UID STORE has the client's default time limit; this routes it
  /// through [_endSessionOnTimeout] like SEARCH and FETCH.
  Future<StoreImapResult> _uidStore(
    MessageSequence sequence,
    List<String> flags, {
    StoreAction? action,
    bool? silent,
  }) =>
      _endSessionOnTimeout(
        'UID STORE',
        (client) =>
            client.uidStore(sequence, flags, action: action, silent: silent),
      );

  /// 7.7.1 Q1 (Harold, "q1 1"): UID MOVE gets the same 2-minute limit and
  /// the same session end. enough_mail 2.1.7 sends MOVE with NO response
  /// limit and offers no parameter for one (`_copyOrMove`,
  /// `imap_client.dart:597-600`), so the limit is a Dart `.timeout` on the
  /// returned future; its [TimeoutException] is a no-response error to
  /// [isNoResponse]. The server may still finish a MOVE after the app stops
  /// waiting; the chunked mover's verification and the next scan read where
  /// the message actually is.
  Future<GenericImapResult> _uidMove(
    MessageSequence sequence, {
    required String targetMailboxPath,
  }) =>
      _endSessionOnTimeout(
        'UID MOVE',
        (client) => client
            .uidMove(sequence, targetMailboxPath: targetMailboxPath)
            .timeout(kImapResponseTimeout),
      );

  /// True when [error] means the server did not answer in time: enough_mail's
  /// response timeout (`ImapException('timeout')`, `client_base.dart:312-317`
  /// via `imap_client.dart:2790`) or its write timeout (a `dart:async`
  /// [TimeoutException] from the socket flush, `client_base.dart:260`).
  @visibleForTesting
  static bool isNoResponse(Object error) =>
      (error is ImapException && error.message == 'timeout') ||
      error is TimeoutException;

  /// Sprint 79 7.7.1 Q2 (Harold, "q2 1"): ONE timeout ends the session.
  ///
  /// Every command that has a time limit (SELECT, UID SEARCH, UID FETCH, UID
  /// STORE, LIST, and UID MOVE since 7.7.1 Q1) is sent through here. Before this, a timed-out command
  /// failed alone and the scan went on to the next folder or message on the
  /// SAME dead connection, where each command waited its own full limit -- a
  /// server that stopped answering cost 2 minutes per remaining step. Now the
  /// client is discarded and [ImapServerNotRespondingException] is thrown. It
  /// is a [UserFacingConnectionException], so `isSessionFatal` is true and
  /// every per-item catch on the path rethrows it; the scan fails once, with a
  /// sentence the user can read.
  ///
  /// UID MOVE has no library limit, so [_uidMove] adds one before it comes
  /// here (7.7.1 Q1).
  Future<T> _endSessionOnTimeout<T>(
    String command,
    Future<T> Function(ImapClient client) send,
  ) async {
    final client = _imapClient;
    if (client == null) {
      throw ConnectionException('Not connected - call loadCredentials first');
    }
    try {
      return await send(client);
    } catch (e) {
      if (!isNoResponse(e)) rethrow;
      _logger.e('[IMAP] $command: the server did not respond in time ($e); '
          'closing the session so no later command waits on it');
      await _discardClient(client);
      throw ImapServerNotRespondingException(command, e);
    }
  }

  /// [ISSUE #145] Fetch message details using UID FETCH for stable identifiers
  /// F177 (Sprint 62): test-only injection of a fake [ImapClient] so the
  /// batched fetch path is unit-testable against scripted SEARCH/FETCH
  /// responses without a live server. Production code never calls this;
  /// [loadCredentials] remains the only production path that sets the
  /// client.
  @visibleForTesting
  void debugSetImapClient(ImapClient client) {
    _imapClient = client;
    _currentMailbox = null;
  }

  /// F192 (Sprint 77): test seam -- run the proactive reconnect NOW instead of
  /// after 50 operations, so a test can prove the reconnect uses the same
  /// server, encryption and username as the first connection.
  @visibleForTesting
  Future<void> debugReconnectNow() {
    _operationCount = _reconnectThreshold;
    return _checkAndReconnect();
  }

  /// Sprint 77 final review: test seam -- make the proactive reconnect happen
  /// after [operations] more counted operations, so a test can put the
  /// reconnect INSIDE a chunked move or a search instead of before it.
  @visibleForTesting
  void debugReconnectAfter(int operations) {
    _operationCount = _reconnectThreshold - operations;
  }

  /// Sprint 77 final review: test seam -- whether the adapter holds a client.
  /// After a refused sign-in it must not.
  @visibleForTesting
  bool get debugHasClient => _imapClient != null;

  /// F177 (Sprint 62): the universal within-folder fetch batch size.
  ///
  /// Every UID FETCH is bounded to at most this many messages, so at no
  /// point does the adapter hold more than one batch of full MIME content
  /// in memory. 20 was set with Harold (2026-08-19) from the Sprint 61
  /// forensics: an unbounded 137-message fetch retained ~7-10MB per message
  /// and drove the Android app to 817MB-1.4GB PSS, drawing LOW_MEMORY
  /// kills. No folder-size threshold exists on purpose -- a 3-message
  /// folder is simply one batch of 3.
  static const int fetchBatchSize = 20;

  Future<List<EmailMessage>> _fetchMessageDetails(
    MessageSequence sequence,
    String folderName, {
    Future<void> Function(
      List<EmailMessage> batch,
      int fetchedSoFar,
      int totalUids,
    )? onBatch,
  }) async {
    final messages = <EmailMessage>[];

    // F174 (Sprint 62): an EMPTY or unlistable search result must return an
    // empty list, never reach a UID FETCH. Pre-F174, building the fetch
    // command from an empty-mailbox search threw enough_mail's
    // InvalidArgumentException ("no ID added to sequence"), which the
    // per-folder catch converted into "returned 0 messages" with errors=0 --
    // exception-as-control-flow that made a REAL fetch failure equally
    // invisible (confirmed live on [Gmail]/Spam with messagesExists=0,
    // Sprint 61). The empty case is now an explicit, logged non-event; the
    // error path below is reserved for genuine failures.
    final List<int> uids;
    try {
      uids = sequence.toList();
    } on InvalidArgumentException catch (e) {
      _logger.i(
          '[IMAP] _fetchMessageDetails: unlistable search sequence for '
          '"$folderName" (${e.message}) -- treating as empty folder');
      return messages;
    }
    if (uids.isEmpty) {
      _logger.i(
          '[IMAP] _fetchMessageDetails: empty UID list for "$folderName" -- '
          'nothing to fetch');
      return messages;
    }

    // F177: chunk the UID list so each UID FETCH is bounded to
    // [fetchBatchSize] messages. When [onBatch] is provided, each converted
    // batch is handed off and NOT accumulated here -- the caller owns
    // per-batch processing and release; the returned list is empty.
    var fetchedSoFar = 0;
    for (var i = 0; i < uids.length; i += fetchBatchSize) {
      final end =
          (i + fetchBatchSize < uids.length) ? i + fetchBatchSize : uids.length;
      final chunk = MessageSequence.fromIds(uids.sublist(i, end), isUid: true);

      final converted = <EmailMessage>[];
      try {
        // [ISSUE #145] Use UID FETCH to get message UIDs alongside content.
        // F180 (Sprint 63): HEADERS ONLY at this stage -- full bodies are
        // fetched per-message on demand via [fetchFullBody] when (and only
        // when) body-rule evaluation requires one, so at most ONE full body
        // is in flight instead of a whole chunk of 20 (the residual ~1.0GB
        // peak after F177). PEEK keeps the message unread.
        final fetchResult = await _uidFetch(
          chunk,
          'BODY.PEEK[HEADER]',
        );

        for (final mimeMessage in fetchResult.messages) {
          try {
            converted.add(_convertMimeMessage(mimeMessage, folderName));
          } catch (e) {
            _logger.w('Failed to parse message: $e');
            // Continue with other messages
          }
        }
      } catch (e) {
        // 7.7.1 Q2: a session failure keeps its type (see _selectMailbox).
        if (isSessionFatal(e)) rethrow;
        throw FetchException('Failed to fetch message details', e);
      }

      // Sprint 62 code review (H-1): the [onBatch] handoff runs OUTSIDE the
      // fetch guard. onBatch is the scanner's evaluation pipeline; wrapping
      // it above relabeled a rule/provider/DB failure as
      // 'Failed to fetch message details' -- the F174 misdiagnosis class,
      // in the opposite direction.
      fetchedSoFar += end - i;
      if (onBatch != null) {
        await onBatch(converted, fetchedSoFar, uids.length);
      } else {
        messages.addAll(converted);
      }
    }

    return messages;
  }

  /// F180 (Sprint 63): fetch ONE message's full body on demand. The batch
  /// fetch is headers-only; this runs only for messages whose evaluation
  /// genuinely needs the body (body rules / body exceptions undecided), so
  /// at most one full MIME body is in memory at a time. The full converted
  /// message is returned; the caller evaluates against the COMPLETE body
  /// (truncated matching is rejected by design) and releases it.
  @override
  Future<EmailMessage> fetchFullBody(EmailMessage message) async {
    final mime = await _fetchMimeMessage(message, 'fetchFullBody');
    if (mime == null) return message;
    return _convertMimeMessage(mime, message.folderName);
  }

  /// R76-4 (Sprint 78, ADR-0047): the message's plain text for the dev-only
  /// content history -- text/plain when present, else the HTML part converted
  /// to text (enough_mail searches nested parts for both). The rule path
  /// ([fetchFullBody]) selects the same text ([_mimeText]); this method
  /// differs only in that a failed fetch throws.
  @override
  Future<String?> fetchContentText(EmailMessage message) async {
    // A failed fetch THROWS (7.7.1 silent-failure M-3): it is not "no text".
    final mime = await _fetchMimeMessage(message, 'fetchContentText',
        throwOnFailure: true);
    if (mime == null) return null;
    return _mimeText(mime);
  }

  /// Sprint 83 7.7.1 (Harold Q1 = 1): the message text for BOTH the rule path
  /// and the pop-up read -- text/plain, else the HTML part as text
  /// ([selectBodyText]). Before, the rule path kept text/plain only, so a Block
  /// Body rule saved from an HTML-only message could never match it.
  static String? _mimeText(MimeMessage mime) => selectBodyText(
      plain: mime.decodeTextPlainPart(), html: mime.decodeTextHtmlPart());

  /// One message's full MIME source, or null (logged) when it cannot be
  /// fetched. Shared by [fetchFullBody] and [fetchContentText]. With
  /// [throwOnFailure] every failure throws [ContentFetchException] instead of
  /// returning null (the content history must not store a failure as "no
  /// text"); the rule path keeps the null fallback.
  Future<MimeMessage?> _fetchMimeMessage(EmailMessage message, String caller,
      {bool throwOnFailure = false}) async {
    MimeMessage? fail(String why, [Object? e]) {
      if (throwOnFailure) {
        throw ContentFetchException('$caller uid ${message.id}: $why', e);
      }
      return null;
    }

    if (_imapClient == null || message.id.isEmpty) {
      return fail('no IMAP session or empty id');
    }
    final uid = parseImapUid(message.id,
        folderName: message.folderName, context: 'IMAP/$caller');
    if (uid == null) {
      _logger.w('[IMAP] $caller: non-UID id "${message.id}" -- '
          'no body fetched');
      return fail('non-UID id');
    }
    try {
      // Sprint 63 code review (M-1): this runs from evaluateBatch INSIDE the
      // chunked fetch loop, whose UID sequence is bound to the CURRENTLY
      // selected mailbox. Today the caller processes one folder at a time so
      // this select is a no-op; if that invariant ever breaks (interleaved
      // folders, mid-batch reconnect), switching mailboxes here would make
      // the OUTER loop resolve its UIDs against the wrong mailbox. Guard
      // loudly instead of switching silently.
      final selectedBefore = _currentMailbox;
      await _selectMailbox(message.folderName);
      if (selectedBefore != null && selectedBefore != _currentMailbox) {
        _logger.w('[IMAP] $caller SWITCHED mailbox '
            '"$selectedBefore" -> "$_currentMailbox" mid-batch -- '
            'the enclosing chunk loop\'s UID sequence may now be invalid '
            '(caller invariant broken; investigate before trusting results)');
      }
      final fetchResult = await _uidFetch(
        MessageSequence.fromIds([uid], isUid: true),
        'BODY.PEEK[]',
      );
      if (fetchResult.messages.isEmpty) {
        _logger.w('[IMAP] $caller: uid $uid not found in '
            '"${message.folderName}" -- no body fetched');
        return fail('uid not found');
      }
      return fetchResult.messages.first;
    } on ContentFetchException {
      rethrow;
    } catch (e) {
      // 7.7.1 Q2: except a session failure -- the session is gone, so no
      // later fetch can succeed and the scan must stop now.
      if (isSessionFatal(e)) rethrow;
      // A failed body fetch must not fail the whole scan: rule evaluation
      // falls back to the header-only record (its body rules simply cannot
      // match); the content history skips the email (caught by its caller).
      _logger.w('[IMAP] $caller FAILED for uid $uid in '
          '"${message.folderName}": $e -- no body fetched');
      return fail('fetch failed', e);
    }
  }

  /// Test seam: the rule-path conversion ([fetchFullBody] and the scan fetch).
  @visibleForTesting
  EmailMessage debugConvertMimeMessage(MimeMessage mime, String folderName) =>
      _convertMimeMessage(mime, folderName);

  EmailMessage _convertMimeMessage(MimeMessage mimeMessage, String folderName) {
    final headersMap = <String, String>{};
    if (mimeMessage.headers != null) {
      for (final header in mimeMessage.headers!) {
        headersMap[header.name] = header.value ?? '';
      }
    }

    // [ISSUE #145] Use UID instead of sequence ID for stable message identification.
    // UIDs persist across mailbox operations (move, delete) while sequence IDs shift.
    // F302 (Sprint 81): when the server sends no UID (it should always, RFC 3501
    // 6.4.8, so this needs a non-compliant server), the id holds the ONE
    // constant kNoValidImapUid -- never the sequence number, which would be read
    // as a UID later and could name a different message after any delete. The
    // sequence number is kept in its own field for diagnosis only.
    final messageId = mimeMessage.uid?.toString() ?? kNoValidImapUid;
    if (mimeMessage.uid == null) {
      _logger.w('[IMAP] Message has no UID in folder "$folderName" '
          '(sequenceId: ${mimeMessage.sequenceId}); it is marked as having '
          'no valid UID and no UID action will touch it');
      // F302 R-4: also to the diagnostic file (the console log is not kept in
      // a release build).
      unawaited(DiagnosticLogger.log(
        kind: DiagnosticLogger.kindSkipped,
        context: 'IMAP/convert',
        detail: 'FETCH answer had no UID; id set to the no-valid-UID marker, '
            'sequence ${mimeMessage.sequenceId}. folder "$folderName"',
      ));
    }

    // F91 (Sprint 39): capture the RFC 5322 Message-ID header for
    // post-safe-sender-move source-folder dedup. headersMap keys are the
    // raw header names; look up case-insensitively because servers vary
    // ("Message-ID", "Message-Id", "message-id").
    String? messageIdHeader;
    for (final entry in headersMap.entries) {
      if (entry.key.toLowerCase() == 'message-id') {
        messageIdHeader = EmailMessage.parseMessageId(entry.value);
        break;
      }
    }

    return EmailMessage(
      id: messageId,
      from: mimeMessage.from?.first.email ?? '',
      subject: mimeMessage.decodeSubject() ?? '',
      body: _mimeText(mimeMessage) ?? '',
      headers: headersMap,
      receivedDate: mimeMessage.decodeDate() ?? DateTime.now(),
      folderName: folderName,
      messageIdHeader: messageIdHeader,
      imapSequenceNumber: mimeMessage.sequenceId,
    );
  }

  String _formatImapDate(DateTime date) {
    // RFC 3501 date format: 1-Jan-2025
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day}-${months[date.month - 1]}-${date.year}';
  }

  CanonicalFolder _getCanonicalFolder(String folderName) {
    final lowerName = folderName.toLowerCase();
    if (lowerName == 'inbox') return CanonicalFolder.inbox;
    // Issue #48: AOL uses "Bulk Mail" and "Bulk Email" for spam folders
    if ((lowerName == 'junk') || (lowerName == 'spam') || (lowerName == 'bulk') || (lowerName == 'bulk mail') || (lowerName == 'bulk email')) {
      return CanonicalFolder.junk;
    }
    if (lowerName.contains('trash') || lowerName.contains('deleted')) {
      return CanonicalFolder.trash;
    }
    if (lowerName.contains('sent')) return CanonicalFolder.sent;
    if (lowerName.contains('draft')) return CanonicalFolder.drafts;
    if (lowerName.contains('archive')) return CanonicalFolder.archive;
    return CanonicalFolder.custom;
  }
}

/// Sprint 38 Round 1 (extending F6c Phase 2 to IMAP): result of an
/// incremental IMAP UID-since fetch.
///
/// `emails` is the list of messages with UID > startUid (empty if no new
/// messages exist). `newCursor` is the highest UID seen during this scan
/// -- caller persists it as `account_folder_cursors.cursor_value` so the
/// next scan resumes from `newCursor + 1`.
///
/// Unlike Gmail's IncrementalFetchResult there is no `expired` state for
/// IMAP. UIDs are monotonically increasing per RFC 3501 (subject to
/// UIDVALIDITY changes; if UIDVALIDITY changes mid-mailbox, the
/// `UID startUid+1:*` search returns zero results and the scan
/// silently picks up from the new UIDVALIDITY -- a rare edge case
/// acceptable for V1).
class ImapIncrementalFetchResult {
  final List<EmailMessage> emails;
  final int newCursor;

  const ImapIncrementalFetchResult({
    required this.emails,
    required this.newCursor,
  });

  factory ImapIncrementalFetchResult.empty({required int newCursor}) =>
      ImapIncrementalFetchResult(emails: const [], newCursor: newCursor);
}
