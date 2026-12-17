/// F67d T-1 (Sprint 88, Issue #607; AC-2): Settings > Privacy & Logging has a
/// "Privacy policy" row that opens the policy URL in the browser, the same row
/// on Windows, Android, iPhone and iPad (Apple guideline 5.1.1(i): a link
/// "within the app in an easily accessible manner").
///
/// Mounts the REAL SettingsScreen over a real (FFI) test database and taps the
/// row; the launcher is the `SettingsScreen.debugLaunchUrl` seam.
///
/// What this does NOT catch: that the platform browser really opens (a manual
/// tap per platform, AC-2), and that the page at the URL is up.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_email_spam_filter/ui/screens/settings_screen.dart';

import '../helpers/database_test_helper.dart';
import '../helpers/db_widget_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(DatabaseTestHelper.initializeFfi);

  late DatabaseTestHelper testHelper;
  final opened = <Uri>[];

  setUp(() async {
    testHelper = DatabaseTestHelper();
    await testHelper.setUp();
    opened.clear();
  });

  tearDown(() async {
    SettingsScreen.debugLaunchUrl = null;
    await testHelper.tearDown();
  });

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await mountAndLoadDbWidget(
          tester, MaterialApp(home: SettingsScreen(key: UniqueKey())));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
  }

  Future<void> tapRow(WidgetTester tester) async {
    final row = find.byKey(const Key('privacy_policy_link'));
    await tester.scrollUntilVisible(row, 200.0,
        scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: row, matching: find.text('Privacy policy')),
        findsOneWidget);
    await tester.tap(row);
    await tester.pump();
    await tester.pump();
  }

  test('the URL is the published policy page', () {
    expect(SettingsScreen.privacyPolicyUrl,
        'https://myemailspamfilter.com/legal/PRIVACY_POLICY.html');
  });

  testWidgets('tapping the row opens the policy URL', (tester) async {
    SettingsScreen.debugLaunchUrl = (uri) async {
      opened.add(uri);
      return true;
    };
    await mount(tester);
    await tapRow(tester);

    expect(opened, [Uri.parse(SettingsScreen.privacyPolicyUrl)]);
    expect(find.textContaining('Could not open'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('a link that cannot open says so and shows the address',
      (tester) async {
    SettingsScreen.debugLaunchUrl = (uri) async => false;
    await mount(tester);
    await tapRow(tester);

    expect(
        find.textContaining(
            'Could not open the browser. The privacy policy is at '
            '${SettingsScreen.privacyPolicyUrl}'),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('a launcher that throws is shown the same way', (tester) async {
    SettingsScreen.debugLaunchUrl = (uri) async => throw StateError('no app');
    await mount(tester);
    await tapRow(tester);

    expect(find.textContaining('Could not open the browser.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 11));
  });
}
