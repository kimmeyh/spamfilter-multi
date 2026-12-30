/// F67c T-2, worker half (Sprint 88; R-3, R-5, R-8): `IosBackgroundScanWorker`
/// scans one account per run, the accounts taking turns.
///
/// Live and read-only modes: the worker passes no scan mode; the shared core
/// reads each account's mode, exactly as on Windows and Android (covered by
/// the core's own mode tests). The test below proves the worker hands every
/// account to that core, whatever its mode.
///
/// What these tests do NOT catch: a run that iOS ends before the R-8 line is
/// written (iOS gives about 30 s; the line is awaited before `run` returns,
/// and T-5 on the iPad reads it), and the real BGTaskScheduler resubmit
/// (T-1 covers the adapter; the device log covers the OS).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/providers/email_scan_provider.dart';
import 'package:my_email_spam_filter/core/services/background_scan_core.dart';
import 'package:my_email_spam_filter/core/services/background_scan_ios_worker.dart';

AccountScanOutcome _done(int n) => AccountScanOutcome(
      emailsProcessed: n,
      deletedCount: 0,
      movedCount: 0,
      safeCount: 0,
      unmatchedCount: 0,
      errorCount: 0,
      scanProvider: EmailScanProvider(),
    );

AccountScanOutcome _timeLimited() => AccountScanOutcome.skipped(
    BackgroundScanCore.timeLimitReason, EmailScanProvider(),
    stopped: true, timeLimited: true);

AccountScanOutcome _skip(String why) =>
    AccountScanOutcome.skipped(why, EmailScanProvider());

class _Run {
  _Run(this.accounts, {Map<String, String>? settings})
      : settings = settings ?? {};

  final List<String> accounts;
  final Map<String, String> settings;
  final scanned = <String>[];
  final completed = <String>[];
  final lines = <String>[];
  final events = <String>[];
  var scheduled = 0;
  AccountScanOutcome Function(String id) outcome = (_) => _done(3);
  Object? failWith;
  DateTime clock = DateTime(2026, 12, 15, 9);

  Future<bool> go() => IosBackgroundScanWorker.run(
        launchedAt: DateTime(2026, 12, 15, 9),
        timeLimit: const Duration(seconds: 25),
        now: () => clock,
        setUp: () async {},
        scheduleNext: () async {
          scheduled++;
          events.add('schedule');
          return true;
        },
        enabledAccountIds: () async {
          if (failWith != null) throw failWith!;
          return accounts;
        },
        readSetting: (k) async {
          final v = settings[k];
          return (v == null || v.isEmpty) ? null : v;
        },
        writeSetting: (k, v) async => settings[k] = v,
        scanOne: (id, left) async {
          scanned.add(id);
          events.add('scan');
          return outcome(id);
        },
        complete: (id, _) async => completed.add(id),
        log: (d) async => lines.add(d),
      );
}

void main() {
  group('turn order (pure)', () {
    test('starts at the account whose turn it is, then wraps', () {
      expect(iosRunOrder(['a', 'b', 'c'], 'b'), ['b', 'c', 'a']);
      expect(iosRunOrder(['a', 'b', 'c'], null), ['a', 'b', 'c']);
      expect(iosRunOrder(['a', 'b', 'c'], 'gone'), ['a', 'b', 'c'],
          reason: 'an account turned off or removed starts at the first');
    });

    test('a completed scan passes the turn on and clears the streak', () {
      final s = nextIosTurnState(
          order: ['a', 'b', 'c'],
          scannedId: 'c',
          timeLimited: false,
          previous: (nextAccount: 'c', streakAccount: 'c', streak: 1));
      expect(s, (nextAccount: 'a', streakAccount: null, streak: 0));
    });

    test('the first time-limit stop keeps the turn (retried first)', () {
      final s = nextIosTurnState(
          order: ['a', 'b'],
          scannedId: 'a',
          timeLimited: true,
          previous: (nextAccount: 'a', streakAccount: null, streak: 0));
      expect(s, (nextAccount: 'a', streakAccount: 'a', streak: 1));
    });

    test('a second time-limit stop in a row passes the turn on', () {
      final s = nextIosTurnState(
          order: ['a', 'b'],
          scannedId: 'a',
          timeLimited: true,
          previous: (nextAccount: 'a', streakAccount: 'a', streak: 1));
      expect(s.nextAccount, 'b');
      expect(s.streak, 2);
    });

    test('nothing scanned keeps the state', () {
      const prev = (nextAccount: 'b', streakAccount: null, streak: 0);
      expect(
          nextIosTurnState(
              order: ['a', 'b'],
              scannedId: null,
              timeLimited: false,
              previous: prev),
          prev);
    });

    test('a malformed streak setting reads as no streak', () {
      expect(parseIosStreak('a@x.com|2'), (account: 'a@x.com', count: 2));
      expect(parseIosStreak('garbage'), (account: null, count: 0));
      expect(parseIosStreak('a|x'), (account: null, count: 0));
      expect(parseIosStreak(null), (account: null, count: 0));
    });
  });

  group('IosBackgroundScanWorker.run', () {
    test('asks for the next run FIRST, scans one account, passes the turn',
        () async {
      final r = _Run(['a', 'b', 'c']);
      expect(await r.go(), isTrue);
      expect(r.scheduled, 1);
      expect(r.events, ['schedule', 'scan'],
          reason: 'the next run is asked for before the scan (R-3)');
      expect(r.scanned, ['a']);
      expect(r.completed, ['a']);
      expect(r.settings[kIosNextAccountKey], 'b');
    });

    test('three runs scan each account once, in turn', () async {
      final settings = <String, String>{};
      final order = <String>[];
      for (var i = 0; i < 3; i++) {
        final r = _Run(['a', 'b', 'c'], settings: settings);
        await r.go();
        order.addAll(r.scanned);
      }
      expect(order, ['a', 'b', 'c']);
    });

    test('a time-limit stop: line says so, the account is retried first',
        () async {
      final settings = <String, String>{};
      final r1 = _Run(['a', 'b'], settings: settings)
        ..outcome = (_) => _timeLimited();
      await r1.go();
      expect(r1.lines.single, contains('stopped at time limit'));
      expect(r1.completed, isEmpty, reason: 'no export or notification');
      final r2 = _Run(['a', 'b'], settings: settings);
      await r2.go();
      expect(r2.scanned, ['a']);
    });

    test('two time-limit stops in a row pass the turn on (no starvation)',
        () async {
      final settings = <String, String>{};
      for (var i = 0; i < 2; i++) {
        await (_Run(['a', 'b'], settings: settings)
              ..outcome = (_) => _timeLimited())
            .go();
      }
      final r3 = _Run(['a', 'b'], settings: settings);
      await r3.go();
      expect(r3.scanned, ['b']);
    });

    test('a skipped account is passed over within the run', () async {
      final r = _Run(['a', 'b'])
        ..outcome = (id) => id == 'a' ? _skip('busy') : _done(2);
      await r.go();
      expect(r.scanned, ['a', 'b']);
      expect(r.completed, ['b']);
      expect(r.lines.single, contains('passed over'));
      expect(r.lines.single, contains('completed, 2 emails'));
    });

    test('every enabled account id is handed to the core in turn', () async {
      // The worker has no mode branch and reads no mode: it hands each id to
      // scanOne and the core applies that account's mode. The ids are only
      // labels; no mode is set here (5.1.2 F14: the old name claimed more).
      final settings = <String, String>{};
      final seen = <String>[];
      for (var i = 0; i < 2; i++) {
        final r = _Run(['live@x.com', 'readonly@x.com'], settings: settings);
        await r.go();
        seen.addAll(r.scanned);
      }
      expect(seen, ['live@x.com', 'readonly@x.com']);
    });

    test('no time left: no scan starts', () async {
      final r = _Run(['a'])..clock = DateTime(2026, 12, 15, 9, 0, 22);
      await r.go();
      expect(r.scanned, isEmpty);
      expect(r.lines.single, contains('no time left'));
    });

    test('no enabled account: one line, no scan', () async {
      final r = _Run([]);
      expect(await r.go(), isTrue);
      expect(r.scanned, isEmpty);
      expect(r.lines.single,
          contains('no account has background scanning on'));
    });

    // 5.1.2 F1 (Sprint 88): before the per-account catch, a throw from one
    // account's scan left the run and every later run started at it again.
    // What this does NOT catch: a scan that hangs instead of throwing (the
    // core's time limit covers that).
    test('one account that throws does not stop the turns: the next account '
        'is scanned, the line names the failure, the run returns false',
        () async {
      final settings = <String, String>{};
      final r = _Run(['a', 'b'], settings: settings)
        ..outcome = (id) => id == 'a' ? throw StateError('server down') : _done(2);
      expect(await r.go(), isFalse);
      expect(r.scanned, ['a', 'b']);
      expect(r.completed, ['b']);
      expect(r.lines.single, contains('server down'));
      expect(r.lines.single, contains('completed, 2 emails'));
      expect(settings[kIosNextAccountKey], 'a',
          reason: 'the turn moved on past b');
    });

    test('every account throws: "failed: no account scanned"', () async {
      final r = _Run(['a', 'b'])..outcome = (_) => throw StateError('boom');
      expect(await r.go(), isFalse);
      expect(r.scanned, ['a', 'b']);
      expect(r.lines.single, contains('failed: no account scanned'));
    });

    test('a failure still writes the R-8 line and returns false', () async {
      final r = _Run(['a'])..failWith = StateError('db gone');
      expect(await r.go(), isFalse);
      expect(r.lines.single, contains('failed'));
      expect(r.lines.single, contains('db gone'));
    });

    test('the R-8 line has launch time, account, result and elapsed ms', () {
      expect(
          iosLaunchLine(
              launchedAt: DateTime(2026, 12, 15, 9),
              accountId: 'user@gmail.com',
              result: 'completed, 3 emails',
              elapsedMs: 1200),
          'launch 2026-12-15T09:00:00.000 account u***@gmail.com '
          'result completed, 3 emails elapsed 1200ms');
    });
  });
}
