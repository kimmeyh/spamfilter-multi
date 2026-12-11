/// q24 (Sprint 87, MV-4 iPad): Results confirmations must not queue.
///
/// Harold added about 120 safe senders from the AOL Results screen. Each one
/// called `showSnackBar`, which QUEUES behind the SnackBar that is showing, so
/// the confirmations kept appearing, one after another, on the provider and
/// account setup screens he opened next (IMG_0023-0025). The fix is
/// `showLatestSnackBar`: hide the current SnackBar, then show the new one.
///
/// **What these tests do NOT catch** (CLAUDE.md IMP-1): a NEW SnackBar call
/// site on the Results screen that bypasses the helper. The source test below
/// pins the three sites that exist today (the action outcome and the two
/// failure messages); it cannot know about a fourth added later.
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
        expect(source.substring(at, at + 400).contains('showLatestSnackBar('),
            isTrue,
            reason: 'a burst of failures queues the same way: $marker');
      }
    });
  });
}
