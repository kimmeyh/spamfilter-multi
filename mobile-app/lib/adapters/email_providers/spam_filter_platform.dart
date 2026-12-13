/// Core abstraction layer for all email platforms
/// 
/// This interface defines the unified API that all email provider adapters
/// must implement, allowing the spam filter to work seamlessly across
/// Gmail, Outlook, IMAP servers, and any future email platforms.
library;

import '../../core/models/batch_action_result.dart';
import '../../core/models/email_message.dart';
import '../../core/models/evaluation_result.dart';
import 'email_provider.dart';

/// Unified abstraction for email platform operations
abstract class SpamFilterPlatform {
  /// Platform identifier (e.g., 'gmail', 'outlook', 'aol', 'imap')
  String get platformId;

  /// Human-readable platform name for UI display
  String get displayName;

  /// Authentication method supported by this platform
  AuthMethod get supportedAuthMethod;

  /// Load and validate credentials for this platform
  /// 
  /// Throws [AuthenticationException] if credentials are invalid
  /// Throws [ConnectionException] if unable to connect to server
  Future<void> loadCredentials(Credentials credentials);

  /// Fetch messages with platform-specific optimization
  /// 
  /// Parameters:
  /// - [daysBack]: Number of days to search backward from today
  /// - [folderNames]: List of folder/mailbox names to search in
  /// 
  /// Returns list of [EmailMessage] objects with standardized format
  /// 
  /// Throws [FetchException] if unable to retrieve messages
  Future<List<EmailMessage>> fetchMessages({
    required int daysBack,
    required List<String> folderNames,
  });

  /// F180 (Sprint 63): fetch the FULL body for one already-fetched message.
  ///
  /// The scan pipeline fetches HEADERS-ONLY batches and defers body
  /// retrieval to the moment a specific message actually needs body-rule
  /// evaluation -- at most one full body is then in flight at a time (the
  /// remaining lever after F177's m=20 chunking; peak was ~1.0GB with 20
  /// full MIME bodies per chunk). Body matching is always against the FULL
  /// body -- truncated matching was rejected by design (Harold, Sprint 63
  /// planning: body rules must match the entire body, never a stub).
  ///
  /// Returns a copy of [message] with its body populated. Providers whose
  /// fetch path already returns full bodies inherit the mixin default
  /// (returns the message unchanged).
  Future<EmailMessage> fetchFullBody(EmailMessage message);

  /// R76-4 (Sprint 78, ADR-0047 item 6): the plain text of ONE message, for
  /// the dev-only content history and (Sprint 83, F323) the pop-up's Block
  /// Body read (`PopupBodyFetcher`). It selects the same text as
  /// [fetchFullBody] (Sprint 83 7.7.1, Harold Q1 = 1: text/plain, else the
  /// HTML part as text, nested parts walked; `content_text_extractor.dart`
  /// `selectBodyText`). Unlike [fetchFullBody], which degrades to the message
  /// it was given, it reports failure. Null ONLY when the message has no text; a
  /// failed fetch THROWS [ContentFetchException] (7.7.1 silent-failure M-3: a
  /// null for both stored a failed fetch permanently as "no body", and later
  /// sightings never fetch again). Providers without a real implementation
  /// inherit the mixin's named no-op.
  Future<String?> fetchContentText(EmailMessage message);

  /// Apply compiled rules with platform-native filtering when available
  ///
  /// Some platforms (Gmail, Outlook) support server-side filtering which
  /// can be more efficient than client-side regex matching.
  /// 
  /// Parameters:
  /// - [messages]: List of messages to evaluate
  /// - [compiledRegex]: Map of rule names to compiled regex patterns
  /// 
  /// Returns list of [EvaluationResult] indicating matched rules per message
  Future<List<EvaluationResult>> applyRules({
    required List<EmailMessage> messages,
    required Map<String, Pattern> compiledRegex,
  });

  /// Execute action (delete, move, mark) with platform-specific API
  /// 
  /// Parameters:
  /// - [message]: The email message to act upon
  /// - [action]: The action to perform
  /// 
  /// Throws [ActionException] if action fails
  /// Configure the folder to use for deleted rule emails
  /// 
  /// Parameters:
  /// - [folderName]: Name of the folder to move deleted emails to (null = use provider default)
  /// 
  /// Each platform has its own default:
  /// - IMAP: 'Trash'
  /// - Gmail: 'TRASH' (trash label)
  void setDeletedRuleFolder(String? folderName);

  Future<void> takeAction({
    required EmailMessage message,
    required FilterAction action,
  });

  /// Move message to a specific folder/label
  ///
  /// Parameters:
  /// - [message]: The email message to move
  /// - [targetFolder]: The folder/label to move to (platform-specific naming)
  ///
  /// Throws [ActionException] if move fails
  Future<void> moveToFolder({
    required EmailMessage message,
    required String targetFolder,
  });

  /// Mark message as read
  ///
  /// Parameters:
  /// - [message]: The email message to mark as read
  ///
  /// Throws [ActionException] if operation fails
  ///
  /// [ISSUE #138] Added for enhanced deleted email processing
  Future<void> markAsRead({
    required EmailMessage message,
  });

  /// Apply flag/label/category to message with rule name
  ///
  /// Parameters:
  /// - [message]: The email message to flag
  /// - [flagName]: The flag/label/category name (typically rule name)
  ///
  /// Provider-specific behavior:
  /// - Gmail: Creates label "SpamFilter/{flagName}" and applies it
  /// - IMAP: Adds keyword "$SpamFilter-{flagName}" if server supports custom keywords
  /// - AOL: Same as IMAP (uses IMAP keywords)
  ///
  /// Throws [ActionException] if operation fails
  /// Returns silently if provider does not support flagging (e.g., IMAP server without PERMANENTFLAGS \*)
  ///
  /// [ISSUE #138] Added for enhanced deleted email processing
  Future<void> applyFlag({
    required EmailMessage message,
    required String flagName,
  });

  /// List available folders with platform-specific names
  /// 
  /// Returns list of [FolderInfo] with canonical folder types
  Future<List<FolderInfo>> listFolders();

  /// Test connection and authentication without fetching data
  /// 
  /// Useful for validating credentials during account setup
  Future<ConnectionStatus> testConnection();

  /// Disconnect and cleanup resources
  ///
  /// Should be called when done with this platform instance
  Future<void> disconnect();

  // --- Batch Operations (Issue #144) ---
  // Batch methods for processing multiple emails in one operation.
  // Adapters should override for native batch support (IMAP sequence sets, Gmail batch API).
  // Default implementations are provided by BatchOperationsMixin.

  /// Mark multiple messages as read in a single batch operation.
  Future<BatchActionResult> markAsReadBatch(List<EmailMessage> messages);

  /// Apply flag/keyword to multiple messages in a single batch operation.
  Future<BatchActionResult> applyFlagBatch(List<EmailMessage> messages, String flagName);

  /// Move multiple messages to a target folder in a single batch operation.
  Future<BatchActionResult> moveToFolderBatch(List<EmailMessage> messages, String targetFolder);

  /// Execute an action on multiple messages in a single batch operation.
  Future<BatchActionResult> takeActionBatch(List<EmailMessage> messages, FilterAction action);

  /// F91 (Sprint 39): find messages in [folderName] whose RFC 5322
  /// `Message-ID` header equals [messageId].
  ///
  /// Used for post-safe-sender-move source-folder dedup: after a
  /// safe-sender message is moved out of (for example) AOL Bulk Mail, AOL's
  /// classifier re-injects a COPY with a NEW UID and the SAME Message-ID.
  /// This search locates that copy so it can be moved to Trash.
  ///
  /// Returns the list of [EmailMessage] in [folderName] that match (empty
  /// when none match). Providers that use labels rather than folders (Gmail
  /// OAuth) or have no concept of header search return an empty list via the
  /// [BatchOperationsMixin] default.
  ///
  /// [messageId] must include the angle brackets as captured from the header
  /// (for example `<abc@host>`). Matching is case-insensitive per the IMAP
  /// `SEARCH HEADER` semantics in RFC 3501.
  Future<List<EmailMessage>> searchByMessageId(
    String folderName,
    String messageId,
  );
}

/// Mixin providing default single-message fallback implementations for batch operations.
///
/// [ISSUE #144] Adapters that do not have native batch support can mix this in
/// to get working batch methods that process messages one at a time.
/// Adapters with native batch support (IMAP, Gmail) should override these methods.
mixin BatchOperationsMixin implements SpamFilterPlatform {
  /// F180 default: providers whose fetch already returns full bodies (mock,
  /// demo, any adapter not yet converted to headers-first) need no second
  /// phase -- the message is returned unchanged. Headers-first adapters
  /// (IMAP, Gmail) override this with a real per-message body fetch.
  @override
  Future<EmailMessage> fetchFullBody(EmailMessage message) async => message;

  /// R76-4 default: a NAMED no-op (ADR-0047 item 6) -- demo, mock and Outlook
  /// providers store no body text. IMAP and Gmail override it.
  @override
  Future<String?> fetchContentText(EmailMessage message) async => null;

  @override
  Future<BatchActionResult> markAsReadBatch(List<EmailMessage> messages) async {
    final succeeded = <String>[];
    final failed = <String, String>{};
    for (final message in messages) {
      try {
        await markAsRead(message: message);
        succeeded.add(message.id);
      } catch (e) {
        failed[message.id] = e.toString();
      }
    }
    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  @override
  Future<BatchActionResult> applyFlagBatch(
    List<EmailMessage> messages,
    String flagName,
  ) async {
    final succeeded = <String>[];
    final failed = <String, String>{};
    for (final message in messages) {
      try {
        await applyFlag(message: message, flagName: flagName);
        succeeded.add(message.id);
      } catch (e) {
        failed[message.id] = e.toString();
      }
    }
    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  @override
  Future<BatchActionResult> moveToFolderBatch(
    List<EmailMessage> messages,
    String targetFolder,
  ) async {
    final succeeded = <String>[];
    final failed = <String, String>{};
    for (final message in messages) {
      try {
        await moveToFolder(message: message, targetFolder: targetFolder);
        succeeded.add(message.id);
      } catch (e) {
        failed[message.id] = e.toString();
      }
    }
    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  @override
  Future<BatchActionResult> takeActionBatch(
    List<EmailMessage> messages,
    FilterAction action,
  ) async {
    final succeeded = <String>[];
    final failed = <String, String>{};
    for (final message in messages) {
      try {
        await takeAction(message: message, action: action);
        succeeded.add(message.id);
      } catch (e) {
        failed[message.id] = e.toString();
      }
    }
    return BatchActionResult(succeededIds: succeeded, failedIds: failed);
  }

  /// F91 (Sprint 39): default no-op for providers without folder-scoped
  /// header search (Gmail OAuth uses labels, demo has no server). Returns an
  /// empty list so the scanner's dedup step is a safe no-op. The IMAP adapter
  /// overrides this with a real `UID SEARCH HEADER Message-ID` query.
  @override
  Future<List<EmailMessage>> searchByMessageId(
    String folderName,
    String messageId,
  ) async {
    return const [];
  }
}

/// Authentication methods supported by various platforms
enum AuthMethod {
  /// No authentication required (Demo mode)
  none,

  /// OAuth 2.0 (Google, Microsoft, Yahoo)
  oauth2,

  /// App-specific password (AOL, iCloud, Yahoo)
  appPassword,

  /// Basic username/password authentication (Generic IMAP)
  basicAuth,

  /// API key (ProtonMail Bridge)
  apiKey,
}

/// Actions that can be performed on email messages
enum FilterAction {
  /// Permanently delete the message
  delete,

  /// Move to junk/spam folder
  moveToJunk,

  /// Move to a specific folder
  moveToFolder,

  /// Mark as read without moving
  markAsRead,

  /// Mark as spam/junk
  markAsSpam,
}

/// Information about an email folder/mailbox
class FolderInfo {
  /// Platform-specific folder identifier
  final String id;

  /// Display name in platform's native format
  final String displayName;

  /// Standardized folder type (INBOX, JUNK, TRASH, SENT, etc.)
  final CanonicalFolder canonicalName;

  /// Number of messages in folder (if available)
  final int? messageCount;

  /// Whether this folder can be written to
  final bool isWritable;

  /// Character used by this provider to separate folder path components.
  ///
  /// For most IMAP servers and Gmail labels this is '/'. Some IMAP servers
  /// (notably early Cyrus and some Dovecot configurations) use '.' or ':'.
  /// The value is sourced from the provider's LIST response where available
  /// (enough_mail exposes it as [Mailbox.pathSeparator]) or defaulted to '/'
  /// for providers where the delimiter is fixed or not yet implemented.
  final String hierarchyDelimiter;

  const FolderInfo({
    required this.id,
    required this.displayName,
    required this.canonicalName,
    this.messageCount,
    this.isWritable = true,
    this.hierarchyDelimiter = '/',
  });

  @override
  String toString() => '$displayName (${canonicalName.name})';
}

/// Standardized folder types across all platforms
enum CanonicalFolder {
  inbox,
  junk,
  trash,
  sent,
  drafts,
  archive,
  custom,
}

/// Result of connection test
class ConnectionStatus {
  /// Whether connection was successful
  final bool isConnected;

  /// Error message if connection failed
  final String? errorMessage;

  /// Additional server information (version, capabilities, etc.)
  final Map<String, dynamic>? serverInfo;

  const ConnectionStatus({
    required this.isConnected,
    this.errorMessage,
    this.serverInfo,
  });

  /// Factory for successful connection
  factory ConnectionStatus.success({Map<String, dynamic>? serverInfo}) {
    return ConnectionStatus(
      isConnected: true,
      serverInfo: serverInfo,
    );
  }

  /// Factory for failed connection
  factory ConnectionStatus.failure(String errorMessage) {
    return ConnectionStatus(
      isConnected: false,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    if (isConnected) {
      return 'Connected${serverInfo != null ? ' - $serverInfo' : ''}';
    }
    return 'Failed: $errorMessage';
  }
}

/// Exception thrown during authentication
class AuthenticationException implements Exception {
  final String message;
  final dynamic originalError;

  AuthenticationException(this.message, [this.originalError]);

  @override
  String toString() => 'AuthenticationException: $message';
}

/// F239 (Sprint 75): Gmail could not renew this account's sign-in without
/// the user. The account is flagged ("Sign In Again" in the account list),
/// its tokens are kept, and a background scan records a SKIP rather than a
/// failure -- the user must act; retrying on a timer cannot fix it.
class GmailSignInRequiredException extends AuthenticationException {
  static const String reason = 'Gmail needs you to sign in again';

  /// User-facing text that says what went wrong in THIS attempt, for example
  /// "You signed in as X. To fix Y, sign in with Y." Shown after [reason].
  final String? detail;

  GmailSignInRequiredException({this.detail, dynamic originalError})
      : super(reason, originalError);

  /// Review (Sprint 75): the base class drops the cause, so a release-build
  /// log said only "needs you to sign in again" and the cause of a renewal
  /// failure could not be diagnosed. The cause's TYPE is safe to log.
  @override
  String toString() => 'GmailSignInRequiredException: $reason'
      '${originalError == null ? '' : ' (cause: ${originalError.runtimeType})'}';
}

/// Exception thrown during connection
class ConnectionException implements Exception {
  final String message;
  final dynamic originalError;

  ConnectionException(this.message, [this.originalError]);

  @override
  String toString() => 'ConnectionException: $message';
}

/// A [ConnectionException] that carries a sentence safe and useful to show
/// the user (F192, Sprint 77).
///
/// `ErrorMessages.humanize` maps a plain [ConnectionException] to "check your
/// internet connection", which is wrong for a mistyped server name, a refused
/// STARTTLS upgrade or a certificate the app could not verify. [userMessage]
/// never contains an exception class name, a stack trace or a password.
class UserFacingConnectionException extends ConnectionException {
  /// Plain-language text for the screen.
  final String userMessage;

  UserFacingConnectionException(super.message, this.userMessage,
      [super.originalError]);
}

/// q26 (Sprint 87, Harold "q26 2"): the IMAP server accepted the connection
/// (TCP and TLS finished) but sent no greeting in time, or closed the
/// connection before it. The network reached the server, so the generic "check
/// your internet connection" text is usually wrong for it. (A local network
/// drop in the same second also lands here; "Try again later" still fits.)
///
/// Deliberately NOT a [UserFacingConnectionException]: that type is
/// session-fatal ([isSessionFatal]), and a greeting stall keeps the reconnect
/// retry a TCP timeout has (register q27 = 1).
class ImapGreetingStallException extends ConnectionException {
  /// Plain-language text for the screen.
  static const String userMessage = 'The email server accepted the '
      'connection but did not respond. Try again later.';

  ImapGreetingStallException(super.message, [super.originalError]);
}

/// Sprint 77 final review: true for a failure that belongs to the whole
/// account SESSION, not to one message, folder or chunk.
///
/// - [AuthenticationException]: the server refused the sign-in (a wrong or
///   changed password, found at the first connection or at a reconnect).
/// - [UserFacingConnectionException]: the connection was refused with a
///   reason the user must read (certificate changed, STARTTLS refused, the
///   server busy or unavailable at sign-in).
///
/// THE RULE: a catch that exists so one item's failure does not stop the
/// others ("continue with the next chunk", "dedup must never break the scan")
/// must rethrow these. No later item can succeed without a session, and
/// absorbing them turns a sign-in failure into "completed with failures".
/// This is the same shape as the F224 rule for `ScanCancelledException`; it is
/// one predicate so every catch on the reconnect path agrees on the list.
bool isSessionFatal(Object error) =>
    error is AuthenticationException || error is UserFacingConnectionException;

/// F276 (Sprint 80): whether a listed No Rule email is still in its folder.
enum MessagePresence {
  /// Still in the folder.
  present,

  /// Not found in the folder: deleted, or (IMAP) moved -- IMAP cannot tell
  /// the two apart, because a UID belongs to one folder.
  absent,

  /// Gmail: the message exists but no longer carries the folder's label
  /// (moved to another label, or to Trash).
  moved,
}

/// F276 (Sprint 80): an adapter that can say, in its open session, which of
/// a folder's message ids still exist. Optional: a platform that does not
/// implement it is simply not checked (its rows stay as they are). A separate
/// interface rather than a [SpamFilterPlatform] member, so the many test
/// fakes of [SpamFilterPlatform] need no change.
abstract class MessagePresenceChecker {
  /// The presence of each id in [ids] in [folderName]. Ids the provider could
  /// not answer for are left out of the map. Session-fatal errors
  /// ([isSessionFatal]) propagate; other failures throw too, and the caller
  /// leaves the rows unchanged.
  Future<Map<String, MessagePresence>> checkMessagesPresent({
    required String folderName,
    required List<String> ids,
  });
}

/// Exception thrown during message fetching
class FetchException implements Exception {
  final String message;
  final dynamic originalError;

  FetchException(this.message, [this.originalError]);

  @override
  String toString() => 'FetchException: $message';
}

/// R76-4: one message's content text could not be fetched (network, token,
/// message gone). Distinct from "the message has no text", which is null.
/// The dev-only content history skips the email so the next scan retries it.
class ContentFetchException implements Exception {
  final String message;
  final Object? originalError;

  ContentFetchException(this.message, [this.originalError]);

  @override
  String toString() => 'ContentFetchException: $message';
}

/// Exception thrown during action execution
class ActionException implements Exception {
  final String message;
  final FilterAction action;
  final dynamic originalError;

  ActionException(this.message, this.action, [this.originalError]);

  @override
  String toString() => 'ActionException (${action.name}): $message';
}
