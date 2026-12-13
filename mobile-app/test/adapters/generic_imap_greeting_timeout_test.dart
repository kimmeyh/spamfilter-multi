/// F371 (Sprint 87): the provider IMAP connect (AOL, Gmail IMAP, Yahoo, iCloud)
/// bounds the wait for the server greeting.
///
/// Before F371 the provider path used enough_mail's `connectToServer`, which
/// returns the greeting future with no timeout (`client_base.dart:117-121`,
/// enough_mail 2.1.7) and never ends it when the server closes first
/// (`imap_client.dart:331-336`). A server that accepted the connection and sent
/// nothing stalled the account silently.
///
/// These tests run a REAL TLS server on loopback and drive
/// `GenericIMAPAdapter.loadCredentials` for the AOL platform id, so the
/// provider branch of `_connectAndLogin` is the code under test (not the
/// Custom IMAP connector, which already bounded its greeting).
///
/// OS behavior assumed identical on Windows, Android and iPhone (ADR-0042):
/// dart:io `SecureSocket` and the default `SecurityContext`; the code is
/// shared Dart with no platform branch.
///
/// What these tests do NOT catch: a real provider's certificate chain, a
/// server that sends a partial greeting line and stalls (the same
/// `greetingReceived.timeout` covers it, but no test sends one), and the
/// 20 s production value (tests inject a short limit).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:my_email_spam_filter/adapters/email_providers/email_provider.dart';
import 'package:my_email_spam_filter/adapters/email_providers/generic_imap_adapter.dart';
import 'package:my_email_spam_filter/adapters/email_providers/spam_filter_platform.dart';
import 'package:my_email_spam_filter/core/security/imap_certificate_trust.dart';
import 'package:my_email_spam_filter/core/security/imap_connect_diagnostics.dart';
import 'package:my_email_spam_filter/util/error_messages.dart';

import '../helpers/database_test_helper.dart';
import '../helpers/fake_imap_server.dart';

/// A TLS server that completes the handshake and then does [onAccept].
class _TlsServer {
  _TlsServer._(this._server);

  final SecureServerSocket _server;
  final List<Socket> sockets = [];
  final List<Completer<void>> closed = [];

  int get port => _server.port;

  static Future<_TlsServer> start(
      SecurityContext context, void Function(Socket) onAccept) async {
    final secure =
        await SecureServerSocket.bind(InternetAddress.loopbackIPv4, 0, context);
    final server = _TlsServer._(secure);
    secure.listen((socket) {
      final done = Completer<void>();
      server.sockets.add(socket);
      server.closed.add(done);
      // The client closing its end shows as the stream ending.
      socket.listen((_) {}, onError: (_) {}, onDone: () {
        if (!done.isCompleted) done.complete();
      });
      onAccept(socket);
    }, onError: (_) {});
    return server;
  }

  Future<void> close() async {
    for (final s in sockets) {
      s.destroy();
    }
    await _server.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecurityContext serverContext;
  late DatabaseTestHelper db;
  final lines = <String>[];

  setUpAll(() {
    DatabaseTestHelper.initializeFfi();
    serverContext = fixtureServerContext(1);
    // Self-signed fixture: trust it for THIS test process only, so the
    // handshake is a real, validating one (hostname included).
    SecurityContext.defaultContext
        .setTrustedCertificates('$tlsFixtureDir/cert.pem');
  });

  setUp(() async {
    db = DatabaseTestHelper();
    await db.setUp();
    lines.clear();
    ImapConnectDiagnostics.resetForTest();
    ImapConnectDiagnostics.logEnabled = () async => true;
    ImapConnectDiagnostics.networkTypeReader = () async => 'wifi';
    ImapConnectDiagnostics.dnsLookup = (h) async => [InternetAddress.loopbackIPv4];
    ImapConnectDiagnostics.sink = (d) async => lines.add(d);
    GenericIMAPAdapter.providerGreetingTimeout =
        const Duration(milliseconds: 500);
  });

  tearDown(() async {
    GenericIMAPAdapter.providerGreetingTimeout = kImapGreetingTimeout;
    ImapConnectDiagnostics.resetForTest();
    await db.tearDown();
  });

  GenericIMAPAdapter adapterFor(int port) => GenericIMAPAdapter(
        imapHost: 'localhost',
        imapPort: port,
        displayName: 'AOL Mail',
        platformId: 'aol',
      );

  final credentials =
      Credentials(email: 'person@example.test', password: 'pw-not-secret');

  test('provider greeting limit defaults to 20 seconds', () {
    expect(kImapGreetingTimeout, const Duration(seconds: 20));
  });

  test('T-1 AC-1: TLS completes and the server stays silent -> '
      'TimeoutException within the limit and a phase=greeting line', () async {
    final server = await _TlsServer.start(serverContext, (_) {});
    addTearDown(server.close);
    final adapter = adapterFor(server.port);

    final watch = Stopwatch()..start();
    // q26 (Sprint 87): its own type and sentence, not "check your internet".
    await expectLater(
      adapter.loadCredentials(credentials),
      throwsA(isA<ImapGreetingStallException>().having(
          (e) => e.originalError, 'cause', isA<TimeoutException>())),
    );
    watch.stop();

    // Well under the 20 s library default: the injected limit ended it.
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    expect(server.sockets, hasLength(1),
        reason: 'the TLS handshake completed, so this is the greeting branch');

    await ImapConnectDiagnostics.settleForTest();
    expect(lines, hasLength(1));
    expect(lines.single, contains('phase=greeting'));
    expect(lines.single, isNot(contains('phase=tcp+tls')));
    expect(lines.single, contains('error=TimeoutException'));
    // NOT caught: the exact wording of the rest of the line (F347 tests).
  });

  test('T-2 AC-2: TLS completes and the server closes before greeting -> '
      'SocketException at once, phase=greeting', () async {
    final server = await _TlsServer.start(serverContext, (s) => s.destroy());
    addTearDown(server.close);
    final adapter = adapterFor(server.port);

    final watch = Stopwatch()..start();
    await expectLater(
      adapter.loadCredentials(credentials),
      throwsA(isA<ImapGreetingStallException>().having(
          (e) => e.originalError, 'cause', isA<SocketException>())),
    );
    watch.stop();
    // Ends on the close, not on the 500 ms limit.
    expect(watch.elapsed, lessThan(const Duration(milliseconds: 450)));

    await ImapConnectDiagnostics.settleForTest();
    expect(lines.single, contains('phase=greeting'));
    expect(lines.single, contains('error=SocketException'));
  });

  test('T-3 AC-3: a server that greets connects and signs in normally',
      () async {
    final server = await FakeImapServer.implicitTls(serverContext);
    addTearDown(server.close);
    final adapter = adapterFor(server.port);

    await adapter.loadCredentials(credentials);

    expect(server.loginCount, 1);
    await ImapConnectDiagnostics.settleForTest();
    expect(lines, isEmpty, reason: 'no failure line on a healthy connect');
  });

  test('T-4 AC-4: after a greeting timeout the server sees the socket closed',
      () async {
    final server = await _TlsServer.start(serverContext, (_) {});
    addTearDown(server.close);
    final adapter = adapterFor(server.port);

    await expectLater(
        adapter.loadCredentials(credentials), throwsA(isA<ConnectionException>()));

    // The client closed its end; the server's stream ended (onDone).
    await server.closed.single.future.timeout(const Duration(seconds: 5),
        onTimeout: () => fail('the abandoned socket was left open'));
    // NOT caught: a leak of some OTHER socket, or the half-closed state where
    // only the write side is shut (the server stream ends in both cases).
  });

  group('q26 (Sprint 87): greeting stall has its own message', () {
    test('the user sees the greeting sentence, not "check your internet"',
        () async {
      final server = await _TlsServer.start(serverContext, (_) {});
      addTearDown(server.close);
      Object? caught;
      try {
        await adapterFor(server.port).loadCredentials(credentials);
      } catch (e) {
        caught = e;
      }
      final text = ErrorMessages.humanize(caught!);
      expect(text, ImapGreetingStallException.userMessage);
      expect(text, isNot(contains('internet')));
      // A greeting stall keeps the reconnect retry (register q27 = 1).
      expect(isSessionFatal(caught), isFalse);
    });

    test('a refused connection (no socket) keeps the network message',
        () async {
      // Bind and close a port so nothing listens on it.
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = probe.port;
      await probe.close();
      Object? caught;
      try {
        await adapterFor(port).loadCredentials(credentials);
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<ConnectionException>());
      expect(caught, isNot(isA<ImapGreetingStallException>()));
      expect(ErrorMessages.humanize(caught!), contains('internet connection'));
    });

    test('greetingStall maps only the greeting phase', () {
      final t = TimeoutException('x');
      expect(GenericIMAPAdapter.greetingStall(t, 'greeting'), isNotNull);
      expect(GenericIMAPAdapter.greetingStall(
          const SocketException('x'), 'greeting'), isNotNull);
      expect(GenericIMAPAdapter.greetingStall(t, 'tcp+tls'), isNull);
      expect(GenericIMAPAdapter.greetingStall(t, null), isNull);
      expect(GenericIMAPAdapter.greetingStall(
          const HandshakeException('x'), 'greeting'), isNull);
    });
    test('a greeting stall on the mid-scan reconnect keeps its own sentence '
        '(improvement review SF M-1)', () async {
      final server = await FakeImapServer.implicitTls(serverContext);
      addTearDown(server.close);
      final adapter = adapterFor(server.port);
      await adapter.loadCredentials(credentials);

      server.silentGreeting = true;
      Object? caught;
      try {
        await adapter.debugReconnectNow();
      } catch (e) {
        caught = e;
      }
      expect(caught, isA<ImapGreetingStallException>());
      expect(ErrorMessages.humanize(caught!),
          ImapGreetingStallException.userMessage);
      expect(isSessionFatal(caught), isFalse);
    });
    // NOT caught: the Custom IMAP path (ImapTlsConnector) still shows the
    // generic network text for a greeting stall; q26 named the provider path.
  });
}
