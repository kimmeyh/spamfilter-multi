// F383 (Sprint 88 Task 3): scan notifications on iOS, through the real
// flutter_local_notifications iOS implementation with its method channel
// mocked, so the calls the app makes to the native side are what is checked.
//
// T-1 (AC-2, R-2, R-4, R-6): the iOS post -- no startup prompt, the same words
// as Android in a plain body, no sound, and a logged failure (not "posted")
// when iOS notifications are off.
// T-2 (AC-1, R-3): turning on background scanning asks for the iOS permission.
// T-3 (AC-3, R-5): the UI process registers for taps on iOS, and a later post
// in the same process does not drop that registration.
//
// What these tests do NOT catch: what iOS itself does with the calls (the
// prompt's look, whether the banner appears, whether a tap reaches the
// callback, whether a tap on a closed app opens Review No Rule Items). Those
// are the T-4 iPad checks with TestFlight upload 1. They also do not catch a
// notification from the background engine's separate plugin instance being
// routed to the wrong engine on tap (one UNUserNotificationCenter delegate per
// process); T-4 step "tap a background notification" settles it.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/platform/platform_capabilities.dart';
import 'package:my_email_spam_filter/core/providers/email_scan_provider.dart';
import 'package:my_email_spam_filter/core/services/background_scan_enabler.dart';
import 'package:my_email_spam_filter/core/services/notification_tap_handler.dart';
import 'package:my_email_spam_filter/core/services/scan_complete_notifier.dart';
import 'package:my_email_spam_filter/core/services/scan_notification_text.dart';
import 'package:my_email_spam_filter/core/storage/settings_store.dart';

const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  Map<String, Object?> permissions = {};

  setUp(() {
    calls = [];
    permissions = {'isEnabled': true, 'isProvisionalEnabled': false};
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    FlutterLocalNotificationsPlatform.instance =
        IOSFlutterLocalNotificationsPlugin();
    PlatformCapabilities.debugOverride =
        PlatformCapabilities(HostPlatform.ios);
    ScanCompleteNotifier.debugResetInitialized();
    ScanCompleteNotifier.choiceOverride = () async => ScanNotifyChoice.every;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      switch (call.method) {
        // The real plugin answers NO to `initialize` when no permission is
        // requested (flutter_local_notifications 22.3.2
        // `FlutterLocalNotificationsPlugin.m:554-556`), which R-2 makes the
        // case. This mock returned true until the iPad log of 2026-12-29
        // showed the difference; keep it matching the plugin.
        case 'initialize':
          return false;
        case 'requestPermissions':
          return true;
        case 'checkPermissions':
          return permissions;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    debugDefaultTargetPlatformOverride = null;
    PlatformCapabilities.debugOverride = null;
    ScanCompleteNotifier.choiceOverride = null;
    ScanCompleteNotifier.debugResetInitialized();
    BackgroundScanEnabler.permissionRequestOverride = null;
  });

  List<String> methods() => calls.map((c) => c.method).toList();

  Future<ScanNotificationOutcome> post() => ScanCompleteNotifier.post(
        accountId: 'user@aol.com',
        mode: ScanMode.readOnly,
        noRule: 2,
        deleted: 1,
        safe: 0,
        errors: 0,
      );

  group('T-1 the iOS post', () {
    test('R-2: initialize asks for no permission (no prompt at startup)',
        () async {
      await post();
      final init = calls.firstWhere((c) => c.method == 'initialize');
      final args = Map<String, Object?>.from(init.arguments as Map);
      expect(args['requestAlertPermission'], isFalse);
      expect(args['requestBadgePermission'], isFalse);
      expect(args['requestSoundPermission'], isFalse);
      expect(methods(), isNot(contains('requestPermissions')));
    });

    test('R-4: same title and words as Android, plain body, no sound',
        () async {
      expect(await post(), ScanNotificationOutcome.posted);
      final show = calls.singleWhere((c) => c.method == 'show');
      final args = Map<String, Object?>.from(show.arguments as Map);
      final text = ScanNotificationText.build(
          accountId: 'user@aol.com',
          mode: ScanMode.readOnly,
          noRule: 2,
          deleted: 1,
          safe: 0,
          errors: 0);
      expect(args['title'], text.title);
      expect(args['body'], text.plainBody);
      expect(args['body'], 'No rule 2 Deleted 1 Safe 0');
      // Android's HTML body has the same words once its tags are removed.
      expect(text.htmlBody.replaceAll(RegExp(r'</?s>'), ''), args['body']);
      expect(args['body'] as String, isNot(contains('<s>')));
      final platform =
          Map<String, Object?>.from(args['platformSpecifics'] as Map);
      expect(platform['presentSound'], isFalse);
    });

    test('R-6: iOS notifications off -> failed, nothing shown', () async {
      permissions = {'isEnabled': false, 'isProvisionalEnabled': false};
      expect(await post(), ScanNotificationOutcome.failed);
      expect(methods(), contains('checkPermissions'));
      expect(methods(), isNot(contains('show')));
    });

    test('R-6: provisional permission still posts', () async {
      permissions = {'isEnabled': false, 'isProvisionalEnabled': true};
      expect(await post(), ScanNotificationOutcome.posted);
      expect(methods(), contains('show'));
    });

    test('the sign-in-needed post has sound', () async {
      expect(
          await ScanCompleteNotifier.postSignInNeeded(accountId: 'u@gmail.com'),
          isTrue);
      final show = calls.singleWhere((c) => c.method == 'show');
      final args = Map<String, Object?>.from(show.arguments as Map);
      final platform =
          Map<String, Object?>.from(args['platformSpecifics'] as Map);
      expect(platform['presentSound'], isTrue);
    });

    test('details per platform: Android and Windows unchanged', () {
      PlatformCapabilities.debugOverride =
          PlatformCapabilities(HostPlatform.android);
      expect(ScanCompleteNotifier.scanDetailsFor(1).android?.channelId,
          ScanCompleteNotifier.noRuleChannelId);
      expect(ScanCompleteNotifier.scanDetailsFor(1).iOS, isNull);
      PlatformCapabilities.debugOverride =
          PlatformCapabilities(HostPlatform.windows);
      expect(ScanCompleteNotifier.scanDetailsFor(0).windows, isNotNull);
      expect(ScanCompleteNotifier.signInDetails.windows, isNotNull);
      PlatformCapabilities.debugOverride =
          PlatformCapabilities(HostPlatform.ios);
      expect(ScanCompleteNotifier.scanDetailsFor(0).iOS, isNotNull);
    });

    test('notificationsOffReason: each answer', () {
      expect(ScanCompleteNotifier.notificationsOffReason(), isNull);
      expect(
          ScanCompleteNotifier.notificationsOffReason(androidEnabled: true),
          isNull);
      expect(
          ScanCompleteNotifier.notificationsOffReason(androidEnabled: false),
          contains('Android'));
      const off = NotificationsEnabledOptions(
          isEnabled: false,
          isAlertEnabled: false,
          isBadgeEnabled: false,
          isSoundEnabled: false,
          isProvisionalEnabled: false,
          isCriticalEnabled: false,
          isProvidesAppNotificationSettingsEnabled: false,
          isCarPlayEnabled: false);
      expect(ScanCompleteNotifier.notificationsOffReason(iosOptions: off),
          contains('iOS'));
    });
  });

  group('T-2 turning on background scanning asks once, on iOS too', () {
    test('requestPermissions(alert, sound) is sent', () async {
      await BackgroundScanEnabler.requestNotificationPermissionIfNeeded();
      final req = calls.singleWhere((c) => c.method == 'requestPermissions');
      final args = Map<String, Object?>.from(req.arguments as Map);
      expect(args['alert'], isTrue);
      expect(args['sound'], isTrue);
      expect(args['badge'], isFalse);
    });

    test('Windows asks nothing at runtime', () async {
      PlatformCapabilities.debugOverride =
          PlatformCapabilities(HostPlatform.windows);
      await BackgroundScanEnabler.requestNotificationPermissionIfNeeded();
      expect(calls, isEmpty);
    });
  });

  group('T-3 taps on iOS', () {
    test('registersTaps: iOS, Android, Windows yes; undecided no', () {
      expect(NotificationTapHandler.registersTaps(NotificationDelivery.iosAlert),
          isTrue);
      expect(
          NotificationTapHandler.registersTaps(
              NotificationDelivery.androidChannel),
          isTrue);
      expect(
          NotificationTapHandler.registersTaps(
              NotificationDelivery.windowsToast),
          isTrue);
      expect(
          NotificationTapHandler.registersTaps(NotificationDelivery.undecided),
          isFalse);
    });

    test('the UI process registers on iOS, and a later post keeps it',
        () async {
      final ok = await NotificationTapHandler.initialize(
          navigatorKey: GlobalKey<NavigatorState>());
      expect(ok, isTrue);
      expect(methods().where((m) => m == 'initialize'), hasLength(1));
      // A post in the same process (Test Background Scan) must not
      // initialize again: that would replace the tap callback with none.
      expect(await post(), ScanNotificationOutcome.posted);
      expect(methods().where((m) => m == 'initialize'), hasLength(1));
      // What this does NOT catch: whether iOS delivers the tap to this
      // callback, and a cold-start tap (T-4 on the iPad).
    });
  });
}
