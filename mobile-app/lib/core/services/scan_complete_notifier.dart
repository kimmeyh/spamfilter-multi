/// F287 (Sprint 79): posts the background-scan completion notification on
/// BOTH platforms through one plugin and one text builder.
///
/// Until Sprint 79 only Android posted one; Windows never did -- two Windows
/// services existed (`WindowsNotificationService`, a placeholder for plugin
/// 16.x, and `WindowsToastNotificationService`, ADR-0018's PowerShell toast)
/// and neither had a caller. Both are removed; `flutter_local_notifications`
/// 22.x supports Windows (Q2 = 2, ADR-0018 superseded).
///
/// ADR-0042:
/// - PARITY: the title, the counts, the mode word and the one-per-account rule
///   come from [ScanNotificationText] on both platforms. Both post only for a
///   COMPLETED scan: the callers skip a stopped or skipped scan before this
///   runs (`BackgroundScanCore.completeAccount` on Android, the `continue` on
///   a skip in the Windows worker).
/// - DECLARED EXCEPTION (delivery): Android posts on a notification channel
///   with an HTML body, so a count the mode did not act on is struck through;
///   a Windows toast has no strikethrough markup, so Windows shows the plain
///   body and the title word alone carries the mode. iOS (F383, Sprint 88)
///   shows the plain body too: the plugin sets the body as plain text
///   (`content.body = arguments[BODY]`, flutter_local_notifications 22.3.2
///   `FlutterLocalNotificationsPlugin.m:720`), so `<s>` would show as
///   literal tags. Each platform's own OS setting turns notifications off
///   (Android POST_NOTIFICATIONS / app notification settings; Windows
///   Settings > System > Notifications; iOS Settings > Notifications).
///
/// F322 (Sprint 83): WHICH completed scans notify.
/// - Windows, iPhone and Android 7.x (API 24-25, no channels): the in-app
///   choice (`SettingsStore.getScanNotifyChoice`, Settings > Background >
///   "Scan notifications"). Default "Only when one or more No Rule items": a scan
///   with No Rule 0 posts nothing ([ScanNotificationOutcome.skippedByChoice]).
/// - DECLARED EXCEPTION (choice), Android 8.0+ (API 26+): the OS owns the
///   choice. EVERY completed scan posts, on one of two channels picked by the
///   No Rule count ([noRuleChannelId] / [nothingToReviewChannelId]); the user
///   silences the second in Android's notification settings, and the in-app
///   choice is NOT read (two controls for one outcome would disagree).
///   Android: developer.android.com/develop/ui/views/notifications/channels
///   ("Users can modify the settings for notification channels"). The
///   sign-in-needed notification is never gated (R-3).
///
/// Best-effort by design: a notification failure must never fail the scan --
/// the scan's persistence is the record; the notification is a courtesy. A
/// failure is written to the diagnostic log so it is not silent.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

import '../providers/email_scan_provider.dart' show ScanMode;
import '../platform/platform_capabilities.dart';
import '../storage/settings_store.dart';
import 'app_environment.dart';
import 'diagnostic_logger.dart';
import 'scan_notification_text.dart';

/// What [ScanCompleteNotifier.post] hands to the plugin -- the test seam.
typedef ScanNotificationShow = Future<void> Function({
  required int id,
  required String title,
  required String body,
  required NotificationDetails details,
});

/// What [ScanCompleteNotifier.post] did, so a worker's log line can tell a
/// deliberate skip from a failure.
enum ScanNotificationOutcome {
  /// Handed to the OS.
  posted,

  /// The user's choice says no notification for this scan (not an error).
  skippedByChoice,

  /// The post failed (reason in the diagnostic log).
  failed,
}

class ScanCompleteNotifier {
  ScanCompleteNotifier._();

  /// Test seam: replaces the read of the saved [ScanNotifyChoice].
  @visibleForTesting
  static Future<ScanNotifyChoice> Function()? choiceOverride;

  /// Test seam: replaces the "does this Android have notification channels"
  /// probe (true = Android 8.0+).
  @visibleForTesting
  static Future<bool> Function()? channelsSupportedOverride;

  /// Ids of the channels the user turned off in Android's settings, read by
  /// the last [ensureAndroidChannels]. Sprint 83 7.7.1: a post to an off
  /// channel shows nothing and `show` still returns normally, so the worker
  /// logged "posted" for a scan the user had silenced. Tests set it together
  /// with [channelsSupportedOverride] (which skips the read).
  @visibleForTesting
  static Set<String> offChannelIds = const {};

  /// F322: channel for a scan with at least one No Rule item. Importance LOW
  /// (no sound, same as the retired `background_scan_channel`). An id and its
  /// importance cannot be changed by the app after the channel exists, so
  /// these are chosen once (Sprint 83 Task 2 card).
  ///
  /// Names (Sprint 83 MV, Harold 2026-11-04): the two sub-notifications are
  /// "Every Completed Scan" and "One or more No Rule Items", the Windows
  /// wording. Each channel is an on/off switch for its own scans: with both on
  /// every scan notifies; with "Every Completed Scan" off only scans with No
  /// Rule items notify. The descriptions, shown under each name in Android's
  /// settings, say this. The ids are unchanged; production (0.23.x) has only
  /// the retired channel, so no user has seen the earlier names.
  static const String noRuleChannelId = 'scan_with_no_rule_channel';
  static const String noRuleChannelName = 'One or more No Rule Items';
  static const String noRuleChannelDescription =
      'Scans that found one or more No Rule items.';

  /// F322: channel for a scan with nothing to review (No Rule 0). The user
  /// silences this one in Android's settings.
  static const String nothingToReviewChannelId =
      'scan_nothing_to_review_channel';
  static const String nothingToReviewChannelName = 'Every Completed Scan';
  static const String nothingToReviewChannelDescription =
      'Scans with nothing to review. Turn this off to be told only when there '
      'are No Rule items.';

  /// The pre-Sprint 83 channel. Never posted to again; deleted when the new
  /// channels are created so Android's list does not show a dead entry.
  static const String retiredChannelId = 'background_scan_channel';

  static final Logger _logger = Logger();

  /// Test seam: replaces the plugin's initialize + show.
  @visibleForTesting
  static ScanNotificationShow? showOverride;

  /// Android channel and HTML body; Windows toast or iOS alert with the plain
  /// body. The test seam is `PlatformCapabilities.debugOverride` (ADR-0049).
  static bool get _isAndroid =>
      PlatformCapabilities.current.notificationDelivery ==
      NotificationDelivery.androidChannel;

  /// F383: whether the plugin was initialized in THIS isolate. On iOS and
  /// Android `initialize` replaces the tap callback the plugin holds
  /// (flutter_local_notifications 22.3.2
  /// `platform_flutter_local_notifications.dart:730` iOS, `:157` Android), so
  /// a post made in the UI process (the iOS Test Background Scan) that
  /// re-initialized without a callback would drop the tap handler. Windows
  /// already returns early once ready (flutter_local_notifications_windows
  /// 3.1.1 `ffi.dart:68-70`). Every caller uses [initializationSettings], so
  /// one registration per isolate is enough. Static, so per isolate.
  static bool _pluginInitialized = false;

  /// Initializes the plugin once per isolate with [initializationSettings].
  /// [NotificationTapHandler] passes its tap callback; everyone else passes
  /// none and, once any registration has run, changes nothing.
  ///
  /// Returns whether the plugin is registered. On iOS the plugin's own answer
  /// is the result of the permission request, not of the registration: with
  /// the three `request*Permission` flags false (R-2) it answers NO without
  /// asking (flutter_local_notifications 22.3.2 `FlutterLocalNotificationsPlugin.m:554-556`),
  /// while the tap callback is already set on the Dart side before the call
  /// (`platform_flutter_local_notifications.dart:730-731`). So on iOS a call
  /// that returns at all has registered. (iPad 0.27.0 log, 2026-12-29: NO was
  /// read as a failure, the next post re-initialized with no callback.)
  static Future<bool?> ensureInitialized(
    FlutterLocalNotificationsPlugin plugin, {
    DidReceiveNotificationResponseCallback? onTap,
  }) async {
    if (_pluginInitialized && onTap == null) return true;
    final ok = await plugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: onTap,
    );
    final registered = ok == true ||
        PlatformCapabilities.current.notificationDelivery ==
            NotificationDelivery.iosAlert;
    if (registered) _pluginInitialized = true;
    return registered;
  }

  @visibleForTesting
  static void debugResetInitialized() => _pluginInitialized = false;

  /// The toast's app name on Windows.
  static const String windowsAppName = 'MyEmailSpamFilter';

  /// The app ID an UNPACKAGED Windows build registers under (the plugin writes
  /// it to HKCU `Software\Classes\AppUserModelId\<id>`); a packaged (MSIX)
  /// build uses its package identity instead. DEV and PROD differ so the two
  /// builds never share a registration (ADR-0035).
  static String get windowsAppUserModelId =>
      AppEnvironment.isDev ? 'MyEmailSpamFilter.Dev' : 'MyEmailSpamFilter.App';

  /// The toast activation callback's COM class id, fixed per environment.
  static String get windowsGuid => AppEnvironment.isDev
      ? '06668ccd-ce68-41ea-9eb4-e1070255a7f3'
      : 'f5b1ae09-8027-4b72-9444-07d620fe3fdc';

  /// The plugin settings BOTH processes register with: the background worker
  /// that posts, and the UI process that receives a click
  /// (`NotificationTapHandler`). On Windows a click is delivered only to a
  /// running process registered under the toast's app ID and GUID, so the two
  /// must never differ -- hence one getter.
  static InitializationSettings get initializationSettings =>
      InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        // F383 R-2: no prompt at startup. The prompt comes when the user turns
        // on background scanning, as on Android
        // (BackgroundScanEnabler.requestNotificationPermissionIfNeeded).
        iOS: const DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        windows: WindowsInitializationSettings(
          appName: windowsAppName,
          appUserModelId: windowsAppUserModelId,
          guid: windowsGuid,
        ),
      );

  // F286: the body is HTML so `<s>` renders as strikethrough; the plugin
  // passes it to Html.fromHtml when this flag is set.
  static const AndroidNotificationDetails _noRuleAndroidDetails =
      AndroidNotificationDetails(
    noRuleChannelId,
    noRuleChannelName,
    channelDescription: noRuleChannelDescription,
    importance: Importance.low,
    priority: Priority.low,
    showWhen: true,
    styleInformation: DefaultStyleInformation(true, false),
  );

  static const AndroidNotificationDetails _nothingToReviewAndroidDetails =
      AndroidNotificationDetails(
    nothingToReviewChannelId,
    nothingToReviewChannelName,
    channelDescription: nothingToReviewChannelDescription,
    importance: Importance.low,
    priority: Priority.low,
    showWhen: true,
    styleInformation: DefaultStyleInformation(true, false),
  );

  /// The details for a completed scan on Android: the channel follows the
  /// No Rule count (T-3).
  @visibleForTesting
  static AndroidNotificationDetails androidDetailsFor(int noRule) =>
      noRule > 0 ? _noRuleAndroidDetails : _nothingToReviewAndroidDetails;

  /// Creates both channels (so Android's settings list them before the first
  /// post) and deletes the retired one. Returns true when this Android has
  /// channels (8.0+): the plugin lists them only there ("On older versions, it
  /// will return an empty list", flutter_local_notifications 22.3.2,
  /// `platform_flutter_local_notifications.dart:584`). Any failure returns
  /// false, which makes the in-app choice apply (the safe direction: it can
  /// only silence a scan the user asked to silence) and is logged.
  static Future<bool> ensureAndroidChannels() async {
    final override = channelsSupportedOverride;
    if (override != null) return override();
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await ensureInitialized(plugin);
      final android = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      await android.createNotificationChannel(const AndroidNotificationChannel(
        noRuleChannelId,
        noRuleChannelName,
        description: noRuleChannelDescription,
        importance: Importance.low,
      ));
      await android.createNotificationChannel(const AndroidNotificationChannel(
        nothingToReviewChannelId,
        nothingToReviewChannelName,
        description: nothingToReviewChannelDescription,
        importance: Importance.low,
      ));
      await android.deleteNotificationChannel(channelId: retiredChannelId);
      final channels = await android.getNotificationChannels();
      // Sprint 83 7.7.1: the LIVE importance (the plugin reads
      // NotificationChannel.getImportance(), FlutterLocalNotificationsPlugin
      // .java:2276), so a channel the user turned off reads Importance.none.
      offChannelIds = {
        for (final c in channels ?? const <AndroidNotificationChannel>[])
          if (c.importance == Importance.none) c.id,
      };
      return channels?.any((c) => c.id == noRuleChannelId) ?? false;
    } catch (e) {
      _logger.w('Notification channel setup failed: $e');
      await DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/post',
        detail: 'notification channel setup FAILED (the in-app choice '
            'applies): ${DiagnosticLogger.describeError(e)}',
      );
      return false;
    }
  }

  static Future<ScanNotifyChoice> _readChoice() async {
    try {
      return await (choiceOverride ?? SettingsStore().getScanNotifyChoice)();
    } catch (e) {
      // A failed read must not hide a scan with mail to review: notify.
      await DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/post',
        detail: 'notification choice unreadable (notifying): '
            '${DiagnosticLogger.describeError(e)}',
      );
      return ScanNotifyChoice.every;
    }
  }

  /// Posts the notification for one account's completed background scan.
  ///
  /// Returns what happened (Sprint 79 7.7.1 M-4, F322): the worker's step line
  /// reports the real outcome instead of an unconditional "done". A failure
  /// never escapes -- the scan itself has already succeeded.
  static Future<ScanNotificationOutcome> post({
    required String accountId,
    required ScanMode mode,
    required int noRule,
    required int deleted,
    required int safe,
    required int errors,
  }) async {
    final android = _isAndroid;
    // F322. Android 8.0+: the channels are the choice (every scan posts, on
    // the channel the No Rule count picks). Everywhere else: the in-app choice.
    final channelsHonored = android && await ensureAndroidChannels();
    if (!channelsHonored && noRule == 0) {
      if (await _readChoice() == ScanNotifyChoice.noRuleOnly) {
        return ScanNotificationOutcome.skippedByChoice;
      }
    }
    if (channelsHonored) {
      final channelId = androidDetailsFor(noRule).channelId;
      if (offChannelIds.contains(channelId)) {
        // The user's choice, made in Android's settings: not an error.
        await DiagnosticLogger.log(
          kind: DiagnosticLogger.kindScan,
          context: 'scan/post',
          detail: 'notification not shown: channel $channelId is turned off '
              'in Android settings',
        );
        return ScanNotificationOutcome.skippedByChoice;
      }
    }
    final text = ScanNotificationText.build(
      accountId: accountId,
      mode: mode,
      noRule: noRule,
      deleted: deleted,
      safe: safe,
      errors: errors,
    );
    final details = scanDetailsFor(noRule);
    final body = android ? text.htmlBody : text.plainBody;
    final id = ScanNotificationText.notificationId(accountId);
    final posted = await _deliver(
        id: id, title: text.title, body: body, details: details, what: 'scan');
    return posted
        ? ScanNotificationOutcome.posted
        : ScanNotificationOutcome.failed;
  }

  /// F301 (Sprint 81): tells the user a Gmail background scan was skipped
  /// because the account needs a new sign-in. Same plugin, same delivery and
  /// same best-effort rule as [post]; plain text on both platforms (the body
  /// has no markup). Its ID differs from the completion ID, so it never
  /// replaces or is replaced by a completion notification.
  ///
  /// Returns whether it was posted. A failure (including notifications turned
  /// off in the OS) never escapes and is written to the diagnostic log.
  static Future<bool> postSignInNeeded({
    required String accountId,
    String providerName = 'Gmail',
  }) {
    final details = signInDetails;
    return _deliver(
      id: ScanNotificationText.signInNeededId(accountId),
      title: ScanNotificationText.signInNeededTitle(accountId,
          providerName: providerName),
      body: ScanNotificationText.signInNeededBody,
      details: details,
      what: 'sign-in-needed',
    );
  }

  static const AndroidNotificationDetails _signInAndroidDetails =
      AndroidNotificationDetails(
    'sign_in_needed_channel',
    'Sign-in needed',
    channelDescription:
        'Tells you when an account must be signed in again to be scanned',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    showWhen: true,
  );

  /// F383: iOS scan post. No sound, as the Android scan channels are
  /// Importance.low (no sound); the plugin adds a sound only when
  /// presentSound is true (flutter_local_notifications 22.3.2
  /// `FlutterLocalNotificationsPlugin.m:851-852`).
  static const DarwinNotificationDetails _scanDarwinDetails =
      DarwinNotificationDetails(presentSound: false);

  /// F383: iOS sign-in-needed post. With sound, as the Android sign-in
  /// channel is Importance.defaultImportance.
  static const DarwinNotificationDetails _signInDarwinDetails =
      DarwinNotificationDetails(presentSound: true);

  /// The details for a completed scan on this platform.
  @visibleForTesting
  static NotificationDetails scanDetailsFor(int noRule) {
    switch (PlatformCapabilities.current.notificationDelivery) {
      case NotificationDelivery.androidChannel:
        return NotificationDetails(android: androidDetailsFor(noRule));
      case NotificationDelivery.iosAlert:
        return const NotificationDetails(iOS: _scanDarwinDetails);
      case NotificationDelivery.windowsToast:
      case NotificationDelivery.undecided:
        return const NotificationDetails(windows: WindowsNotificationDetails());
    }
  }

  /// The details for the sign-in-needed notification on this platform.
  @visibleForTesting
  static NotificationDetails get signInDetails {
    switch (PlatformCapabilities.current.notificationDelivery) {
      case NotificationDelivery.androidChannel:
        return const NotificationDetails(android: _signInAndroidDetails);
      case NotificationDelivery.iosAlert:
        return const NotificationDetails(iOS: _signInDarwinDetails);
      case NotificationDelivery.windowsToast:
      case NotificationDelivery.undecided:
        return const NotificationDetails(windows: WindowsNotificationDetails());
    }
  }

  /// F383 R-6: why the OS will not show a post, or null when it will (or
  /// cannot be asked). [androidEnabled] is
  /// `AndroidFlutterLocalNotificationsPlugin.areNotificationsEnabled`;
  /// [iosOptions] is `IOSFlutterLocalNotificationsPlugin.checkPermissions`.
  /// Both platforms' `show` returns normally and shows nothing when the app's
  /// notifications are off, so this turns that into a logged failure.
  @visibleForTesting
  static String? notificationsOffReason({
    bool? androidEnabled,
    NotificationsEnabledOptions? iosOptions,
  }) {
    if (androidEnabled == false) {
      return 'notifications are turned off for this app '
          '(Android notification permission or app setting)';
    }
    if (iosOptions != null &&
        !iosOptions.isEnabled &&
        !iosOptions.isProvisionalEnabled) {
      return 'notifications are turned off for this app '
          '(iOS Settings > Notifications, or the permission was not given)';
    }
    return null;
  }

  static Future<bool> _deliver({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    required String what,
  }) async {
    try {
      final show = showOverride ?? _pluginShow;
      await show(id: id, title: title, body: body, details: details);
      return true;
    } catch (e) {
      _logger.w('Notification ($what) failed (scan itself unaffected): $e');
      await DiagnosticLogger.log(
        kind: DiagnosticLogger.kindScan,
        context: 'scan/post',
        detail: 'notification ($what) FAILED (scan unaffected): '
            '${DiagnosticLogger.describeError(e)}',
      );
      return false;
    }
  }

  static Future<void> _pluginShow({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
  }) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await ensureInitialized(plugin);
    // Sprint 79 7.7.1 M-5: on Android `show` returns normally when the user
    // denied POST_NOTIFICATIONS (Android 13+) or turned the app's
    // notifications off, and nothing appears. Ask first, and report it as a
    // failure so the log does not read "posted" (flutter_local_notifications
    // 22.3.2, `platform_flutter_local_notifications.dart:624`). F383 R-6: the
    // same on iOS (`checkPermissions`, `.m:596-632`). Both null on Windows,
    // where `show` itself throws when it cannot post.
    final reason = notificationsOffReason(
      androidEnabled: await plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled(),
      iosOptions: await plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.checkPermissions(),
    );
    if (reason != null) throw StateError(reason);
    await plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
