/// F67c T-2, core half (Sprint 88; R-5, ADR-0050 Exception 1): a
/// time-limited background scan (iOS) through the REAL
/// `BackgroundScanCore.scanAccount`, with a probe platform.
///
/// Proven here: (1) a scan still running when the limit passes is stopped and
/// returns `timeLimited` with [BackgroundScanCore.timeLimitReason] on its row;
/// (2) a scan that ends inside the limit is a normal completion; (3) a spacing
/// wait becomes a SKIP with no wait; (4) without a limit (Windows, Android) the
/// path is unchanged.
///
/// What these tests do NOT catch: how long iOS really gives a run (the 25 s
/// start value is measured by T-5 on the iPad), and a stop that lands inside a
/// long IMAP fetch on a real server (the probe's fetch returns on its own; the
/// scanner only checks between steps, so the real overrun is one fetch).
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:my_email_spam_filter/adapters/email_providers/mock_email_provider.dart';
import 'package:my_email_spam_filter/adapters/email_providers/platform_registry.dart';
import 'package:my_email_spam_filter/core/models/email_message.dart';
import 'package:my_email_spam_filter/core/providers/email_scan_provider.dart';
import 'package:my_email_spam_filter/core/providers/rule_set_provider.dart';
import 'package:my_email_spam_filter/core/services/background_scan_core.dart';
import 'package:my_email_spam_filter/core/storage/scan_result_store.dart';
import 'package:my_email_spam_filter/core/storage/settings_store.dart';

import '../../helpers/database_test_helper.dart';

class _SlowPlatform extends MockEmailProvider {
  Duration fetchDelay = Duration.zero;

  @override
  Future<List<EmailMessage>> fetchMessages({
    required int daysBack,
    required List<String> folderNames,
  }) async {
    await Future<void>.delayed(fetchDelay);
    return super.fetchMessages(daysBack: daysBack, folderNames: folderNames);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DatabaseTestHelper.initializeFfi);

  late DatabaseTestHelper helper;
  late _SlowPlatform probe;
  late ScanResultStore store;
  const accountId = 'acct-f67c';

  setUp(() async {
    helper = DatabaseTestHelper();
    await helper.setUp();
    await helper.createTestAccount(accountId);
    store = ScanResultStore(helper.dbHelper);
    probe = _SlowPlatform();
    final previous = PlatformRegistry.overrideFactoryForTest('demo', () => probe);
    addTearDown(() => PlatformRegistry.overrideFactoryForTest('demo', previous));
    BackgroundScanCore.timeLimitStopRetry = const Duration(milliseconds: 20);
    addTearDown(() =>
        BackgroundScanCore.timeLimitStopRetry = const Duration(seconds: 1));
  });

  tearDown(() async {
    BackgroundScanCore.debugClearInFlight();
    await helper.tearDown();
  });

  Future<AccountScanOutcome> scan({Duration? timeLimit}) =>
      BackgroundScanCore.scanAccount(
        accountId: accountId,
        platformId: 'demo',
        ruleSetProvider: RuleSetProvider(),
        settingsStore: SettingsStore(helper.dbHelper),
        scanResultStore: store,
        timeLimit: timeLimit,
      );

  test('a scan past the limit is stopped, timeLimited, reason on the row',
      () async {
    probe.fetchDelay = const Duration(milliseconds: 600);
    final outcome = await scan(timeLimit: const Duration(milliseconds: 100));
    expect(outcome.timeLimited, isTrue);
    expect(outcome.stopped, isTrue);
    expect(outcome.skippedReason, BackgroundScanCore.timeLimitReason);
    final id = outcome.scanProvider.currentScanResultId;
    expect(id, isNotNull);
    final row = (await store.getScanResultById(id!))!;
    expect(row.status, 'interrupted');
    expect(row.errorMessage, BackgroundScanCore.timeLimitReason);
  });

  test('a scan that ends inside the limit completes normally', () async {
    final outcome = await scan(timeLimit: const Duration(seconds: 20));
    expect(outcome.timeLimited, isFalse);
    expect(outcome.stopped, isFalse);
    expect(outcome.skipped, isFalse);
  });

  test('a spacing wait becomes a skip, with no wait', () async {
    await scan(); // a completed scan just now
    final sw = Stopwatch()..start();
    final outcome = await scan(timeLimit: const Duration(seconds: 20));
    expect(outcome.skipped, isTrue);
    expect(outcome.timeLimited, isFalse);
    // 5.1.2 F11: the reason reaches the Test Background Scan snackbar, so it
    // tells the user when to try again and carries no internal wording.
    expect(outcome.skippedReason, contains('Try again in 5 minutes.'));
    expect(outcome.skippedReason, isNot(contains('no wait')));
    expect(sw.elapsed, lessThan(const Duration(seconds: 5)));
  });

  test('without a limit, a slow scan is never stopped (Windows, Android)',
      () async {
    probe.fetchDelay = const Duration(milliseconds: 300);
    final outcome = await scan();
    expect(outcome.timeLimited, isFalse);
    expect(outcome.stopped, isFalse);
    expect(outcome.skipped, isFalse);
  });

  // Sprint 88 Task 4 full suite: under load the time-limit stop landed after
  // the lease and before startScan's reset, which cleared the reason while the
  // coordinator's cancel flag survived; the row read "Cancelled by the user".
  // What this does NOT catch: the core's retry timing itself (the 1 s retry
  // is what delivers the stop once the reset is done; the test above covers
  // the end-to-end stop).
  test('requestStop is refused until startScan has reset, then keeps its reason',
      () async {
    final provider = EmailScanProvider()
      ..setCurrentAccountId(accountId);
    expect(provider.requestStop(BackgroundScanCore.timeLimitReason), isFalse);
    expect(provider.debugPendingCancelReason, isNull,
        reason: 'a refused stop must not leave a reason the reset would drop');
    await provider.startScan(totalEmails: 0, persist: false);
    provider.requestStop(BackgroundScanCore.timeLimitReason);
    expect(provider.debugPendingCancelReason, BackgroundScanCore.timeLimitReason);
  });
}
