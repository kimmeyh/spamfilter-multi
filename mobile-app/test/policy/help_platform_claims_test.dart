/// F167 (Sprint 61): Help content must not describe a Windows-only capability
/// as if it were available everywhere, and must not promise an Android
/// capability that does not exist yet.
///
/// Governed by ADR-0042 (cross-platform parity): differences are allowed where
/// a platform genuinely cannot do something, but they must be EXPLICIT and
/// MINIMAL. Help text is where an unstated difference does the most damage --
/// a user following instructions for a feature their platform does not have
/// concludes the app is broken.
///
/// The defect this pins (found 2026-08-18): `background_scanning.md` named
/// BOTH platform mechanisms -- "the app wakes up the Windows Task Scheduler
/// (or Android WorkManager)". Naming mechanisms per platform is what creates
/// the drift: the text has to be revisited every time a platform's
/// implementation changes, and it was already wrong (Android has no scheduler
/// until F161).
///
/// **Harold's steering, 2026-08-18** -- which changed the fix: "we have not
/// delivered to customers an Android package yet. The scheduler will need to
/// be in place (key requirement) before shipment, so we need to delete the
/// help text about it." So there is NO user to warn: Android ships WITH the
/// scheduler or it does not ship. A "not available on Android yet" caveat
/// would document a limitation no customer will ever encounter, and would
/// then be stale text someone has to remember to remove.
///
/// The rule this leaves: describe the CAPABILITY, not the per-platform
/// mechanism. "The operating system's scheduler" is true on every platform
/// the app ships to, needs no caveat, and cannot drift.
///
/// This is a CONTENT gate, not a behavior gate: it asserts what the shipped
/// Markdown says. It is deliberately narrow -- a broad "no platform words in
/// Help" rule would be wrong, since naming a platform is exactly how an honest
/// platform difference gets communicated.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/storage/settings_store.dart';

void main() {
  group('F167: Help content platform claims (ADR-0042)', () {
    late String backgroundScanning;

    setUpAll(() {
      backgroundScanning =
          File('assets/content/help/background_scanning.md').readAsStringSync();
    });

    test(
        'background-scanning Help names no per-platform scheduler mechanism',
        () {
      // Naming mechanisms is what makes this text drift -- it must be revisited
      // whenever a platform's implementation changes, and it was already wrong
      // about Android. Describing the CAPABILITY instead is true everywhere.
      final mechanismNames = [
        RegExp(r'Android\s+WorkManager', caseSensitive: false),
        RegExp(r'Windows\s+Task\s+Scheduler', caseSensitive: false),
      ];

      for (final pattern in mechanismNames) {
        expect(pattern.hasMatch(backgroundScanning), isFalse,
            reason: 'user-facing Help should describe the capability (the '
                'operating-system scheduler), not the per-platform '
                'mechanism. Naming mechanisms guarantees the text drifts as '
                'implementations change -- it already had, claiming Android '
                'WorkManager scheduling that does not exist.');
      }
    });

    test(
        'background-scanning Help carries no Android-limitation caveat '
        '(Android ships WITH the scheduler or not at all)', () {
      // Harold, 2026-08-18: Android has never shipped to customers, and the
      // scheduler is a KEY REQUIREMENT before it does. So a "not on Android
      // yet" caveat would warn a user who will never exist, and would become
      // stale text the moment F161 lands.
      final staleCaveats = [
        RegExp(r'Windows feature today', caseSensitive: false),
        RegExp(r'no scheduled scan runs yet', caseSensitive: false),
        RegExp(r'not (yet )?available on Android', caseSensitive: false),
      ];

      for (final pattern in staleCaveats) {
        expect(pattern.hasMatch(backgroundScanning), isFalse,
            reason: 'no Android-limitation caveat belongs here: Android ships '
                'with the scheduler in place or it does not ship, so the '
                'caveat would document a limitation no customer encounters '
                'and would then need remembering to delete');
      }
    });

    test('F264 AC-12: background-scanning Help describes the per-account '
        'interval and the per-account new-mail switch', () {
      // What this does NOT catch: the prose being understandable; that is
      // Manual Validation. It pins the facts a user needs and the one stale
      // phrase ("4-hourly") the old fixed list left behind.
      expect(backgroundScanning.contains('5 minutes'), isTrue);
      // F281 (Sprint 78): the maximum is 24 hours, and the control shows
      // only while background scanning is on.
      expect(backgroundScanning.contains('24 hours'), isTrue);
      expect(backgroundScanning.contains('99 hours'), isFalse,
          reason: 'the F264 maximum is gone');
      expect(
          backgroundScanning
              .contains('appears only while background scanning is on'),
          isTrue);
      expect(backgroundScanning.contains('Scan every'), isTrue);
      expect(backgroundScanning.contains('Scan when new mail arrives'), isTrue);
      expect(backgroundScanning.contains('4-hourly'), isFalse,
          reason: 'the old fixed list offered 4 hours and then scheduled '
              'nothing for it; the control is a unit and a number now');
      // The Android timing note, in the Product Owner's words, once.
      expect(
          backgroundScanning.contains('While the phone is idle, expect up to '
              'about 45 minutes between scans, even with a shorter interval.'),
          isTrue);
      expect(backgroundScanning.contains('about an hour'), isFalse);
    });

    test(
        'F283: Review Help describes search and the pop-up, and no longer '
        'describes multi-select', () {
      final review =
          File('assets/content/help/review_no_rule_items.md').readAsStringSync();

      // MV-Q16 removed multi-select and the bulk menu; Help that still taught
      // Ctrl+click, checkboxes or long-press would describe controls that do
      // not exist.
      for (final gone in [
        'Ctrl+click',
        'Shift+click',
        'checkbox',
        'long-press',
        'Apply Rule',
        'Remove Current Rule',
      ]) {
        expect(review.contains(gone), isFalse,
            reason: '"$gone" describes the removed multi-select');
      }
      expect(review.contains('Ctrl+F'), isTrue, reason: 'search (AC-1)');
      expect(review.contains('Showing X of Y emails'), isTrue);
      expect(review.contains('Skip'), isTrue, reason: 'the pop-up (F6)');
      expect(review.contains('the account the email belongs to'), isTrue,
          reason: 'MV-Q17: the pop-up names the account');
    });

    test(
        'F386: Scan History Help states the retention default the code '
        'uses', () {
      // F114 (Sprint 47) raised the default from 7 to 90 days and the Help
      // text kept "default 7 days" for 40 sprints; the F386 Store screenshot
      // of Help showed it. The number is read from SettingsStore, so a
      // future change to the default fails here until Help is updated.
      // What this does NOT catch: a retention number in any other Help file.
      final history =
          File('assets/content/help/scan_history.md').readAsStringSync();
      final days = SettingsStore.defaultScanHistoryRetentionDays;
      expect(history.contains('default $days days'), isTrue,
          reason: 'Help must state the real default ($days days)');
      final stated = RegExp(r'default (\d+) days').allMatches(history);
      expect(stated.map((m) => m.group(1)).toSet(), {'$days'},
          reason: 'no other default may be stated');
    });
  });
}
