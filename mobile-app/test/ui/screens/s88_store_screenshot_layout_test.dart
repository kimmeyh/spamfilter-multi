/// Sprint 88 q45 (Task 6, F386): two old layout flaws seen in the App Store
/// and Play screenshots, tested through the real screens at a phone width.
///
/// 1. Choose Your Email Provider drew a "Coming Soon" header with nothing under
///    it (no provider is in phase 2). It is now drawn only when one exists.
/// 2. Settings at a phone width wrapped "Background" as "Backgrou / nd" and cut
///    the title to "Settin...". Below 600 logical pixels the tab bar scrolls
///    and the tabs take their label width; the title scales down to fit.
///
/// Phone size used: 402 x 874 logical pixels (iPhone 17, the store capture
/// device). OS behavior assumed identical on every platform (ADR-0042): none.
/// The width rule is shared Flutter layout, the same on Windows, Android, iOS.
///
/// What these tests do NOT catch: the "Coming Soon" header when a phase 2
/// provider IS added (no registry seam; the condition is one `any` call), real
/// device fonts that are wider than the test font, and other screens' titles
/// (only Settings, Manage Rules and Manage Safe Senders opt in to fitTitle).
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:my_email_spam_filter/core/providers/email_scan_provider.dart';
import 'package:my_email_spam_filter/core/providers/rule_set_provider.dart';
import 'package:my_email_spam_filter/ui/screens/platform_selection_screen.dart';
import 'package:my_email_spam_filter/ui/screens/settings_screen.dart';
import 'package:my_email_spam_filter/ui/widgets/app_bar_with_exit.dart';

import '../../helpers/database_test_helper.dart';
import '../../helpers/db_widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DatabaseTestHelper.initializeFfi);

  void phoneSize(WidgetTester tester, {double width = 402}) {
    tester.view.physicalSize = Size(width * 3, 874 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('Choose Your Email Provider', () {
    testWidgets('no "Coming Soon" header when no provider is in phase 2',
        (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => EmailScanProvider()),
          ChangeNotifierProvider(create: (_) => RuleSetProvider()),
        ],
        child: const MaterialApp(home: PlatformSelectionScreen()),
      ));
      await tester.pump();

      expect(find.text('Available Now'), findsOneWidget);
      expect(find.text('Coming Soon'), findsNothing);
    });
  });

  group('Settings at a phone width', () {
    const acct = 'gmail-a@example.com';
    const secureStorageChannel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    late DatabaseTestHelper testHelper;

    setUp(() async {
      testHelper = DatabaseTestHelper();
      await testHelper.setUp();
      final store = <String, String>{'saved_accounts': acct};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (call) async {
        switch (call.method) {
          case 'read':
            return store[call.arguments['key'] as String];
          case 'readAll':
            return Map<String, String>.from(store);
        }
        return null;
      });
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, null);
      await testHelper.tearDown();
    });

    Future<void> openSettings(WidgetTester tester, {double width = 402}) async {
      phoneSize(tester, width: width);
      await tester.runAsync(() async {
        await mountAndLoadDbWidget(
          tester,
          MaterialApp(home: SettingsScreen(key: UniqueKey(), accountId: acct)),
          readyWhen: find.byType(TabBarView),
        );
      });
    }

    /// Height of one line of the tab label text.
    double oneLine(WidgetTester tester, String label) {
      final para = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.byType(Tab), matching: find.text(label)));
      return para.getFullHeightForCaret(const TextPosition(offset: 0));
    }

    testWidgets('every tab label is on one line', (tester) async {
      await openSettings(tester);
      for (final label in ['General', 'Account', 'Manual Scan', 'Background']) {
        final text =
            find.descendant(of: find.byType(Tab), matching: find.text(label));
        expect(text, findsOneWidget, reason: label);
        expect(tester.getSize(text).height, lessThan(oneLine(tester, label) * 1.5),
            reason: '"$label" wraps to a second line');
      }
      expect(tester.widget<TabBar>(find.byType(TabBar)).isScrollable, isTrue);
    });

    testWidgets('the Settings title is not cut with an ellipsis',
        (tester) async {
      await openSettings(tester);
      final title = find.descendant(
          of: find.byType(AppBar), matching: find.text('Settings'));
      expect(title, findsOneWidget);
      final para = tester.renderObject<RenderParagraph>(title);
      expect(para.didExceedMaxLines, isFalse,
          reason: 'the title is cut ("Settin...")');
      expect(tester.widget<AppBarWithExit>(find.byType(AppBarWithExit)).fitTitle,
          isTrue);
    });

    testWidgets('a wide window keeps equal-width, non-scrolling tabs',
        (tester) async {
      await openSettings(tester, width: 1000);
      expect(tester.widget<TabBar>(find.byType(TabBar)).isScrollable, isFalse);
    });
  });
}
