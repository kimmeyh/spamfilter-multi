/// q24 (Sprint 87, MV-4 iPad): Results confirmations must not queue.
///
/// Harold added about 120 safe senders from the AOL Results screen. Each one
/// called `showSnackBar`, which QUEUES behind the SnackBar that is showing, so
/// the confirmations kept appearing, one after another, on the provider and
/// account setup screens he opened next (IMG_0023-0025). The fix is
/// `showLatestSnackBar`: empty the SnackBar queue, then show the new one
/// (7.7.1 H1: hiding only the current one left SnackBars queued by the
/// re-process summary).
///
/// **What these tests do NOT catch** (CLAUDE.md IMP-1): a SnackBar queued from
/// ANOTHER file (a shared widget or service using the same ScaffoldMessenger)
/// while Results is open. The gate below counts plain `.showSnackBar(` calls in
/// the Results screen source only.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/ui/screens/results_display_screen.dart';

void main() {
  group('q24: showLatestSnackBar', () {
    testWidgets('THE BUG: two quick confirmations leave ONE SnackBar, the latest',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          }),
        ),
      ));

      showLatestSnackBar(ScaffoldMessenger.of(ctx),
          const SnackBar(content: Text('first'), duration: Duration(seconds: 5)));
      await tester.pumpAndSettle();
      expect(find.text('first'), findsOneWidget);

      showLatestSnackBar(ScaffoldMessenger.of(ctx),
          const SnackBar(content: Text('second'), duration: Duration(seconds: 5)));
      await tester.pumpAndSettle();

      expect(find.text('second'), findsOneWidget,
          reason: 'a plain showSnackBar would still show "first" here and '
              'queue "second" for 5 s later');
      expect(find.text('first'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);

      // Nothing is left in the queue: once "second" times out, no older
      // confirmation appears after it.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing,
          reason: 'with queueing, "first" or "second" would still be showing');
    });

    testWidgets('a burst of 20 drains in one SnackBar lifetime, not twenty',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          }),
        ),
      ));
      for (var i = 0; i < 20; i++) {
        showLatestSnackBar(ScaffoldMessenger.of(ctx),
            SnackBar(content: Text('item $i'), duration: const Duration(seconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(find.text('item 19'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets(
        '7.7.1 H1: a SnackBar queued by a plain showSnackBar is cleared too '
        '(live mode: re-process summary, then outcome, per action)',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          }),
        ),
      ));
      final messenger = ScaffoldMessenger.of(ctx);
      for (var i = 0; i < 5; i++) {
        messenger.showSnackBar(SnackBar(
            content: Text('summary $i'), duration: const Duration(seconds: 3)));
        showLatestSnackBar(messenger,
            SnackBar(content: Text('outcome $i'), duration: const Duration(seconds: 5)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(find.text('outcome 4'), findsOneWidget);
      // One lifetime later NOTHING is left. With hideCurrentSnackBar only,
      // earlier summaries and outcomes stay queued and show one by one.
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing,
          reason: 'queued SnackBars from another path must not survive');
    });
  });

  group('q24: the Results screen uses it', () {
    late String source;
    setUpAll(() {
      source =
          File('lib/ui/screens/results_display_screen.dart').readAsStringSync();
    });

    test('the action outcome and both failure messages call the helper', () {
      // Definition plus three call sites.
      expect(RegExp(r'showLatestSnackBar\(').allMatches(source).length,
          greaterThanOrEqualTo(4));
      final outcome = source.indexOf('void _showActionOutcome(');
      final outcomeEnd = source.indexOf('/// F231 (Sprint 72): show every', outcome);
      expect(source.substring(outcome, outcomeEnd).contains('showLatestSnackBar('),
          isTrue);
      for (final marker in const [
        "'[FAIL] Failed to add safe sender:",
        "'[FAIL] Failed to create block rule:",
      ]) {
        final at = source.indexOf(marker);
        expect(at, greaterThan(-1), reason: marker);
        expect(source.substring(at, at + 400).contains('_showRecordedFailure('),
            isTrue,
            reason: 'a failure must be recorded, then shown: $marker');
      }
    });

    test('7.7.1 H1 gate: no SnackBar on this screen bypasses the helper', () {
      // The only `.showSnackBar(` in the file is the one inside the helper.
      // A new plain call (the re-process summary was one) queues again.
      final plain = RegExp(r'\.showSnackBar\(').allMatches(source).length;
      expect(plain, 1,
          reason: 'route every SnackBar through showLatestSnackBar');
    });

    test('7.7.1 H2: a rule-save failure is recorded before it is shown', () {
      final at = source.indexOf('void _showRecordedFailure(');
      expect(at, greaterThan(-1));
      final body = source.substring(at, source.indexOf('void _showActionOutcome(', at));
      final record = body.indexOf('_sessionActivity.add(');
      final show = body.indexOf('showLatestSnackBar(');
      expect(record, greaterThan(-1));
      expect(show, greaterThan(record));
      expect(body.contains('Duration(seconds: 8)'), isTrue);
    });
  });
}
