// Sprint 88, F386 (R-4) -- App Store screenshots captured on the iOS Simulator.
//
// The `ios-simulator-screens` job in .github/workflows/ios.yml runs this file on
// the iPhone 17 Simulator and on a 13-inch iPad Simulator. It walks the same five
// subjects as the Play and Microsoft Store sets (docs/store-assets/ios/
// ASSET_SPEC.md) through the real app in Demo Mode, and writes one PNG per
// subject. It skips itself unless the job passes the output folder, so
// `scripts/run-integration-tests.py` on Windows runs it as a skipped test.
//
// Run (the job does this):
//   flutter test integration_test/ios_store_screens_test.dart -d <udid> \
//     --dart-define=SCREENSHOT_DIR=<folder> --dart-define=SCREENSHOT_LABEL=iphone
//
// Differences from ios_first_run_screens_test.dart, and why:
// - The WHOLE app is pumped (SpamFilterApp) so the screens show the seeded
//   default rules and the real navigation, as a user sees them.
// - The image is taken at the device's own pixel ratio, so the iPhone 17 gives
//   1206 x 2622 and the 13-inch iPad 2064 x 2752 -- sizes Apple accepts. The
//   first-run test's fixed 2.0 gives 804 x 1748, which Apple rejects.
// - The PNG is written as 24-bit RGB (color type 2): Apple refuses an alpha
//   channel, and the repo gate checks it.
// - Slot 5 seeds the Demo account's background setting instead of tapping the
//   switch: a tap asks for notification permission (F383) and submits a
//   background task, and either can put a dialog or an error over the capture.
//   SpamFilterApp schedules nothing at start (main() does), so the seed only
//   changes what the Background tab shows.
//
// WHAT THIS DOES NOT CATCH: it proves each screen is reached and painted at an
// accepted store size. It does not judge the content; a person reviews each
// image before it is committed (F386 R-6).

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:my_email_spam_filter/core/storage/settings_store.dart';
import 'package:my_email_spam_filter/main.dart' show SpamFilterApp;

import 'helpers/app_harness.dart';

const String _dir = String.fromEnvironment('SCREENSHOT_DIR');
const String _label =
    String.fromEnvironment('SCREENSHOT_LABEL', defaultValue: 'device');

/// The account id Demo Mode uses (platform_selection_screen.dart _startDemoMode).
const String _demoAccountId = 'demo@example.com';

/// Apple's accepted portrait sizes (docs/store-assets/ios/ASSET_SPEC.md).
const Map<String, Set<(int, int)>> _acceptedSizes = {
  'iphone': {(1179, 2556), (1206, 2622), (1260, 2736), (1290, 2796), (1320, 2868)},
  'ipad': {(2064, 2752), (2048, 2732)},
};

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final String? skipReason =
      _dir.isEmpty ? 'SCREENSHOT_DIR not set (iOS Simulator job only)' : null;

  group('F386 App Store screens ($_label)', () {
    HarnessSession? session;

    tearDown(() async {
      WidgetsApp.debugAllowBannerOverride = true;
      await session?.dispose();
    });

    testWidgets('five store subjects in Demo Mode', (tester) async {
      // No DEBUG ribbon in a store image (SpamFilterApp does not turn it off).
      WidgetsApp.debugAllowBannerOverride = false;
      // Light theme on every run: the app follows the system theme
      // (ThemeMode.system), and the store sets are all light (ASSET_SPEC.md).
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      session = await bootDbOnly(tester);
      await SettingsStore().setAccountBackgroundEnabled(_demoAccountId, true);
      await SettingsStore().setAccountBackgroundFrequency(_demoAccountId, 15);

      final key = GlobalKey();
      await tester.pumpWidget(
          RepaintBoundary(key: key, child: const SpamFilterApp()));

      Future<void> waitFor(Finder finder, String what) async {
        final deadline = DateTime.now().add(const Duration(seconds: 30));
        while (finder.evaluate().isEmpty) {
          if (DateTime.now().isAfter(deadline)) {
            final shown = find
                .byType(Text)
                .evaluate()
                .map((e) => (e.widget as Text).data)
                .whereType<String>()
                .take(25)
                .join(' | ');
            fail('timed out waiting for $what; on screen: $shown');
          }
          await tester.pump(const Duration(milliseconds: 100));
        }
        // Let animations and the frame after the last rebuild finish.
        await tester.pump(const Duration(milliseconds: 600));
      }

      Future<void> shoot(String name) async {
        final path = '$_dir/${_label}_$name.png';
        final dpr = tester.view.devicePixelRatio;
        late (int, int) size;
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: dpr);
          final rgba =
              await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          size = (image.width, image.height);
          final file = File(path);
          await file.parent.create(recursive: true);
          await file.writeAsBytes(
              encodeRgbPng(image.width, image.height, rgba!.buffer.asUint8List()));
          image.dispose();
        });
        expect(File(path).existsSync(), isTrue, reason: 'not written: $path');
        final accepted = _acceptedSizes[_label];
        if (accepted != null) {
          expect(accepted.contains(size), isTrue,
              reason: '$path is ${size.$1}x${size.$2} (pixel ratio $dpr); '
                  'Apple accepts $accepted for $_label');
        }
      }

      // 01: first run, no accounts -> Add Account -> choose provider. On a fresh
      // Simulator the keychain is empty, so the app opens on the empty state.
      // On a Windows rehearsal the credential store is the real one (AppPaths
      // does not isolate it), so the app opens on Review No Rule Items; go to
      // the account list, whose button carries the same label. Navigation only:
      // no saved account is opened or scanned.
      await waitFor(
          find.byWidgetPredicate((w) =>
              (w is Text && w.data == 'Add Account') ||
              (w is Tooltip && w.message == 'Select Account')),
          'the first screen');
      if (find.text('Add Account').evaluate().isEmpty) {
        await tester.tap(find.byTooltip('Select Account').first);
      }
      await waitFor(find.text('Add Account'), 'the Add Account button');
      await tester.tap(find.text('Add Account'));
      await waitFor(find.text('Try Demo Mode'), 'the provider list');
      await shoot('01_choose_provider');

      // Demo Mode -> demo scan -> results (opens filtered to "No rule").
      await tester.tap(find.text('Try Demo Mode'));
      await waitFor(find.text('Start Demo Scan (Testing)'), 'the scan screen');
      await tester.tap(find.text('Start Demo Scan (Testing)'));
      await waitFor(find.byTooltip('Clear filter'), 'the filtered results');
      await shoot('03_review_no_rule');

      // 02: the same results with the filter cleared (All: 59).
      await tester.tap(find.byTooltip('Clear filter'));
      await tester.pump(const Duration(milliseconds: 300));
      await waitFor(find.textContaining('All: '), 'the unfiltered results');
      await shoot('02_scan_results');

      // 04: Settings > Manage Rules (seeded default rules).
      await tester.tap(find.byTooltip('Settings').first);
      await waitFor(find.text('Manage Rules'), 'Settings > General');
      await tester.tap(find.text('Manage Rules'));
      await waitFor(find.textContaining(' active'), 'the rule list');
      await shoot('04_manage_rules');

      // 05: back to Settings, Background tab ("Scan every" shows because the
      // Demo account's background setting was seeded on).
      await tester.tap(find.byTooltip('Back').first);
      await waitFor(find.text('Background'), 'the Settings tabs');
      await tester.tap(find.text('Background'));
      await waitFor(find.text('Scan every'), 'the Background tab interval');
      await shoot('05_background_scan');
    });
  }, skip: skipReason);
}

/// Encodes [rgba] (width * height * 4 bytes) as a 24-bit RGB PNG, color type 2.
/// The alpha byte is dropped; every pixel the app paints is opaque.
Uint8List encodeRgbPng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder(copy: false);
  final row = Uint8List(1 + width * 3);
  for (var y = 0; y < height; y++) {
    row[0] = 0; // filter: none
    var o = 1;
    var i = y * width * 4;
    for (var x = 0; x < width; x++) {
      row[o++] = rgba[i];
      row[o++] = rgba[i + 1];
      row[o++] = rgba[i + 2];
      i += 4;
    }
    raw.add(Uint8List.fromList(row));
  }
  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 2) // color type: RGB
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  final out = BytesBuilder(copy: false)
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final typeBytes = type.codeUnits;
    final len = ByteData(4)..setUint32(0, data.length);
    final crc = ByteData(4)..setUint32(0, _crc32([...typeBytes, ...data]));
    out
      ..add(len.buffer.asUint8List())
      ..add(typeBytes)
      ..add(data)
      ..add(crc.buffer.asUint8List());
  }

  chunk('IHDR', ihdr.buffer.asUint8List());
  chunk('IDAT', ZLibCodec(level: 6).encode(raw.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
