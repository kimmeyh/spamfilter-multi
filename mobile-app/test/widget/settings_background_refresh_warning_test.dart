/// F67c T-4 (Sprint 88; AC-4, R-7): the Background App Refresh warning on
/// Settings > Background.
///
/// What these tests do NOT catch: the native read itself
/// (`UIApplication.backgroundRefreshStatus` through AppDelegate's channel) and
/// whether "Open Settings" lands on the app's page; MV step on the iPad.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/services/ios_background_refresh.dart';
import 'package:my_email_spam_filter/ui/widgets/background_refresh_warning_row.dart';

Future<void> _pump(WidgetTester tester, IosBackgroundRefreshStatus status,
    {Future<bool> Function()? open}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: BackgroundRefreshWarningRow(
        readStatus: () async => status,
        openSettings: open ?? () async => true,
      ),
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('off: the R-7 text and an Open Settings button', (tester) async {
    await _pump(tester, IosBackgroundRefreshStatus.denied);
    expect(find.text(BackgroundRefreshWarningRow.offText), findsOneWidget);
    expect(
        BackgroundRefreshWarningRow.offText,
        'Background App Refresh is off for this app. Turn it on in Settings > '
        'General > Background App Refresh, or background scans will not run.');
    expect(find.text('Open Settings'), findsOneWidget);
  });

  testWidgets('not allowed (Low Power Mode): its own text', (tester) async {
    await _pump(tester, IosBackgroundRefreshStatus.restricted);
    expect(
        find.text(BackgroundRefreshWarningRow.restrictedText), findsOneWidget);
  });

  for (final s in [
    IosBackgroundRefreshStatus.available,
    IosBackgroundRefreshStatus.unknown,
    IosBackgroundRefreshStatus.couldNotCheck,
  ]) {
    testWidgets('${s.name}: nothing shown', (tester) async {
      await _pump(tester, s);
      expect(find.byKey(const Key('background_refresh_warning')), findsNothing);
      expect(find.text('Open Settings'), findsNothing);
    });
  }

  testWidgets('Open Settings that fails says where to go', (tester) async {
    await _pump(tester, IosBackgroundRefreshStatus.denied,
        open: () async => false);
    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(find.textContaining('Could not open Settings'), findsOneWidget);
  });

  test('Settings shows the row only behind hasBackgroundRefreshSetting', () {
    // Source wiring check (the screen needs a database to pump). Does NOT
    // catch the row placed in a section the user cannot reach; MV checks it.
    final src =
        File('lib/ui/screens/settings_screen.dart').readAsStringSync();
    expect(
        RegExp(r'if \(PlatformCapabilities\.current\.hasBackgroundRefreshSetting\)\s*'
                r'const BackgroundRefreshWarningRow\(\)')
            .hasMatch(src),
        isTrue);
  });

  test('Test Background Scan has an iOS path (not "not supported")', () {
    // F67c parity: the button runs the iOS worker's scan path in the app, as
    // Windows does. Does NOT catch the scan itself (the core tests do).
    final src =
        File('lib/ui/screens/settings_screen.dart').readAsStringSync();
    expect(
        RegExp(r'mechanism == BackgroundScanMechanism\.bgAppRefresh\)[\s\S]{0,400}'
                r'iosRunTestScan\(_requireAccountId\)')
            .hasMatch(src),
        isTrue);
  });
}
