/// F67c T-1 (Sprint 88; AC-2, R-3, R-4): `IosSchedulerAdapter` keeps ONE
/// BGAppRefreshTask for every account, with the smallest enabled "Scan every"
/// as its earliest begin, and cancels it only when no account is left.
///
/// What these tests do NOT catch: whether workmanager_apple turns the delay
/// into `earliestBeginDate` on a device (read from the plugin source,
/// WorkmanagerPlugin.swift:147-158, and proven by T-5 on the iPad), or whether
/// iOS honors it (iOS decides when a run happens).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/platform/host_platform.dart';
import 'package:my_email_spam_filter/core/platform/platform_capabilities.dart';
import 'package:my_email_spam_filter/core/services/background_scan_scheduler.dart';

class _Fake {
  List<IosEnabledAccount> enabled = [];
  final submits = <Duration>[];
  var cancels = 0;
  var pending = true;
  Object? submitError;

  IosSchedulerAdapter adapter() => IosSchedulerAdapter(
        enabledAccounts: () async => enabled,
        submit: (d) async {
          if (submitError != null) throw submitError!;
          submits.add(d);
        },
        cancelTask: () async => cancels++,
        taskPending: () async => pending,
        now: () => DateTime(2026, 12, 15, 9),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IosSchedulerAdapter', () {
    test('the factory returns it for the bgAppRefresh mechanism', () {
      PlatformCapabilities.debugOverride =
          const PlatformCapabilities(HostPlatform.ios);
      addTearDown(() => PlatformCapabilities.debugOverride = null);
      BackgroundScanSchedulerFactory.overrideForTest(null);
      expect(BackgroundScanSchedulerFactory.instance, isA<IosSchedulerAdapter>());
      expect(BackgroundScanSchedulerFactory.instance.isSupported, isTrue);
    });

    test('schedule: the interval is the earliest begin', () async {
      final f = _Fake();
      expect(
          await f.adapter().schedule(
              accountId: 'a@x.com', intervalMinutes: 30, caller: 't: on'),
          isTrue);
      expect(f.submits, [const Duration(minutes: 30)]);
    });

    test('schedule: the SMALLEST enabled interval wins (one task)', () async {
      final f = _Fake()
        ..enabled = [
          (accountId: 'a@x.com', minutes: 60),
          (accountId: 'b@x.com', minutes: 15),
        ];
      await f.adapter().schedule(
          accountId: 'c@x.com', intervalMinutes: 30, caller: 't: on');
      expect(f.submits.single, const Duration(minutes: 15));
    });

    test('reschedule: the new interval replaces the saved one for that account',
        () async {
      // The saved settings still show 15 for a@x.com; the caller is moving it
      // to 60. The passed value wins, so the task is not left at 15.
      final f = _Fake()..enabled = [(accountId: 'a@x.com', minutes: 15)];
      await f.adapter().schedule(
          accountId: 'a@x.com', intervalMinutes: 60, caller: 't: interval');
      expect(f.submits.single, const Duration(minutes: 60));
    });

    test('schedule: an invalid interval schedules nothing', () async {
      final f = _Fake();
      expect(
          await f.adapter().schedule(
              accountId: 'a@x.com', intervalMinutes: 0, caller: 't: on'),
          isFalse);
      expect(f.submits, isEmpty);
    });

    test('cancel: another enabled account keeps the task, with ITS interval',
        () async {
      final f = _Fake()
        ..enabled = [
          (accountId: 'a@x.com', minutes: 15),
          (accountId: 'b@x.com', minutes: 45),
        ];
      expect(await f.adapter().cancel('a@x.com', caller: 't: off'), isTrue);
      expect(f.cancels, 0);
      expect(f.submits.single, const Duration(minutes: 45));
    });

    test('cancel: the last enabled account cancels the task', () async {
      final f = _Fake()..enabled = [(accountId: 'a@x.com', minutes: 15)];
      expect(await f.adapter().cancel('a@x.com', caller: 't: off'), isTrue);
      expect(f.cancels, 1);
      expect(f.submits, isEmpty);
    });

    test('ensureScheduled: submits for the enabled accounts, cancels for none',
        () async {
      final f = _Fake()..enabled = [(accountId: 'a@x.com', minutes: 20)];
      expect(await f.adapter().ensureScheduled(caller: 't: run'), isTrue);
      expect(f.submits.single, const Duration(minutes: 20));
      f.enabled = [];
      expect(await f.adapter().ensureScheduled(caller: 't: run'), isTrue);
      expect(f.cancels, 1);
    });

    test('a failed submit returns false (never a false success)', () async {
      final f = _Fake()..submitError = StateError('BGTaskScheduler refused');
      expect(
          await f.adapter().schedule(
              accountId: 'a@x.com', intervalMinutes: 30, caller: 't: on'),
          isFalse);
      expect(await f.adapter().ensureScheduled(caller: 't: run'), isTrue,
          reason: 'no enabled account: cancel, which did not fail');
      f.enabled = [(accountId: 'a@x.com', minutes: 30)];
      expect(await f.adapter().ensureScheduled(caller: 't: run'), isFalse);
    });

    test('isScheduled: the account must be enabled AND the task pending',
        () async {
      final f = _Fake()..enabled = [(accountId: 'a@x.com', minutes: 15)];
      expect(await f.adapter().isScheduled('a@x.com'), isTrue);
      expect(await f.adapter().isScheduled('b@x.com'), isFalse);
      f.pending = false;
      expect(await f.adapter().isScheduled('a@x.com'), isFalse);
    });
  });
}
