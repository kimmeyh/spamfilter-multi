/// Sprint 87 Task 15 (Manual Validation MV-5, Harold 2026-12-09): the
/// numbered steps in every provider's Setup dialog were a fixed
/// `Colors.grey[700]`, dim on the dark dialog, and the Choose Your Email
/// Provider page had no visible scroll bar on Windows.
///
/// Path under test (the user-reachable control): the real provider picker >
/// a provider tile > its Setup dialog. Every provider with a Setup dialog is
/// opened in the dark theme; one is also checked in the light theme.
///
/// OS behavior assumed identical on Windows and Android (ADR-0042): none here.
/// This is shared Flutter UI; the scroll bar is shown on every platform, as on
/// the Help screen.
///
/// What these tests do NOT catch: contrast of OTHER fixed greys on the same
/// page (the page subtitle and the tile subtitles still use fixed greys), and
/// how the scroll bar looks on a real Windows window.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:my_email_spam_filter/core/providers/email_scan_provider.dart';
import 'package:my_email_spam_filter/core/providers/rule_set_provider.dart';
import 'package:my_email_spam_filter/ui/screens/platform_selection_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPicker(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => EmailScanProvider()),
        ChangeNotifierProvider(create: (_) => RuleSetProvider()),
      ],
      child: MaterialApp(theme: theme, home: const PlatformSelectionScreen()),
    ));
    await tester.pump();
  }

  /// The first step's text widget inside the open Setup dialog.
  Text firstStepText(WidgetTester tester, String stepStart) {
    final finder = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? '').startsWith(stepStart)),
    );
    expect(finder, findsOneWidget, reason: 'step "$stepStart" is on screen');
    return tester.widget<Text>(finder);
  }

  final dark = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final light = ThemeData(brightness: Brightness.light, useMaterial3: true);

  // tile text -> the start of its first step
  const providers = <String, String>{
    'AOL Mail': 'Go to login.aol.com',
    'Yahoo Mail': 'Go to login.yahoo.com',
    'iCloud Mail': 'Go to account.apple.com',
    'Gmail': 'Click Continue to open Google sign-in',
    'Custom IMAP Server': 'The IMAP server name',
  };

  for (final entry in providers.entries) {
    testWidgets('${entry.key} Setup steps use onSurface in the dark theme',
        (tester) async {
      await pumpPicker(tester, dark);
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();

      final text = firstStepText(tester, entry.value);
      final onSurface =
          Theme.of(tester.element(find.byType(AlertDialog))).colorScheme.onSurface;
      expect(text.style?.color, onSurface);
      expect(text.style?.color, isNot(Colors.grey[700]));
    });
  }

  testWidgets('7.7.1 M-2: the step number uses onPrimary on its primary circle',
      (tester) async {
    await pumpPicker(tester, dark);
    await tester.tap(find.text('AOL Mail'));
    await tester.pumpAndSettle();
    final digit = tester.widget<Text>(find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('1'),
    ));
    final scheme = Theme.of(tester.element(find.byType(AlertDialog))).colorScheme;
    expect(digit.style?.color, scheme.onPrimary,
        reason: 'white on the dark tone-80 primary is ~1.7:1');
  });

  testWidgets('Setup steps use onSurface in the light theme too', (tester) async {
    await pumpPicker(tester, light);
    await tester.tap(find.text('AOL Mail'));
    await tester.pumpAndSettle();

    final text = firstStepText(tester, 'Go to login.aol.com');
    final onSurface =
        Theme.of(tester.element(find.byType(AlertDialog))).colorScheme.onSurface;
    expect(text.style?.color, onSurface);
  });

  testWidgets('the provider page has an always-visible scroll bar on its list',
      (tester) async {
    await pumpPicker(tester, dark);

    final bars = tester.widgetList<Scrollbar>(find.byType(Scrollbar));
    final shown = bars.where((b) => b.thumbVisibility == true).toList();
    expect(shown, hasLength(1));
    // The bar and the page list share one controller, so the thumb tracks
    // the list the user scrolls.
    final list = tester.widget<SingleChildScrollView>(find
        .descendant(
            of: find.byWidget(shown.single),
            matching: find.byType(SingleChildScrollView))
        .first);
    expect(list.controller, isNotNull);
    expect(list.controller, same(shown.single.controller));
  });
}
