/// F386 Microsoft Store listing screenshot gate (Sprint 88, Issue #608). The
/// Windows twin of `play_listing_assets_test.dart` and
/// `ios_listing_assets_test.dart`.
///
/// Microsoft (learn.microsoft.com, MSIX "Screenshots and images", updated
/// 2026-08-24): "Desktop 1366 x 768 pixels or larger. Supports 4K images
/// (3840 x 2160)"; ".png"; up to 10. The slots and capture rules are in
/// `docs/store-assets/windows/ASSET_SPEC.md`.
///
/// Unlike the Play and App Store gates, a MISSING file fails here: the
/// Microsoft listing is live, so its 7 images must always be in the repo. An
/// empty folder reports all 7 as missing and never passes.
///
/// What this does NOT catch: what the image shows (a real address, `[DEV]`,
/// an old screen). That is the per-image review recorded in the sprint plan
/// (F386 R-6).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/png_header.dart';

const String windowsAssetDir = '../docs/store-assets/windows';

/// The 7 slots, in listing order (ASSET_SPEC.md "Slots").
const List<String> windowsScreenshots = [
  '01_choose_provider.png',
  '02_demo_ready_to_scan.png',
  '03_scan_results.png',
  '04_email_quick_actions.png',
  '05_manage_rules.png',
  '06_settings_general.png',
  '07_help.png',
];

/// Every problem with the set in [dir]; empty when the set is correct.
List<String> windowsAssetProblems(String dir) {
  final problems = <String>[];
  final sizes = <String>{};
  for (final name in windowsScreenshots) {
    final f = File('$dir/$name');
    if (!f.existsSync()) {
      problems.add('MISSING $name');
      continue;
    }
    final h = readPngHeader(f);
    if (h.width < 1366 || h.height < 768) {
      problems.add('$name is ${h.width}x${h.height}, below Microsoft\'s '
          '1366x768 minimum');
    }
    if (h.width > 3840 || h.height > 2160) {
      problems.add('$name is ${h.width}x${h.height}, above 3840x2160');
    }
    if (pngHasAlpha(h)) {
      problems.add('$name has an alpha channel (PNG color type '
          '${h.colorType}); save it as 24-bit RGB');
    }
    sizes.add('${h.width}x${h.height}');
  }
  if (sizes.length > 1) {
    problems.add('the set mixes sizes (${sizes.join(', ')}); ASSET_SPEC.md '
        'asks for one size');
  }
  return problems;
}

/// Minimal PNG header bytes (signature plus IHDR) for the failure-path tests.
List<int> fakePng(int width, int height, int colorType) => [
      137, 80, 78, 71, 13, 10, 26, 10, // signature
      0, 0, 0, 13, 73, 72, 68, 82, // IHDR length and type
      width >> 24 & 255, width >> 16 & 255, width >> 8 & 255, width & 255,
      height >> 24 & 255, height >> 16 & 255, height >> 8 & 255, height & 255,
      8, colorType, 0, 0, 0, 0, 0, 0, 0,
    ];

void main() {
  test('the asset specification exists', () {
    expect(File('$windowsAssetDir/ASSET_SPEC.md').existsSync(), isTrue,
        reason: 'ASSET_SPEC.md names the slots this gate checks');
  });

  test('the 7 Microsoft Store screenshots meet the rules', () {
    final problems = windowsAssetProblems(windowsAssetDir);
    expect(problems, isEmpty,
        reason: 'docs/store-assets/windows:\n  ${problems.join('\n  ')}');
  });

  group('failure paths (F386 DoD)', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('f386_'));
    tearDown(() => tmp.deleteSync(recursive: true));

    void writeSet(int width, int height, int colorType) {
      for (final name in windowsScreenshots) {
        File('${tmp.path}/$name').writeAsBytesSync(
            fakePng(width, height, colorType));
      }
    }

    test('an empty folder reports all 7 missing and never passes', () {
      final problems = windowsAssetProblems(tmp.path);
      expect(problems.where((p) => p.startsWith('MISSING')).length, 7);
    });

    test('a correct set passes', () {
      writeSet(1920, 1080, 2);
      expect(windowsAssetProblems(tmp.path), isEmpty);
    });

    test('a 1366x767 image is flagged', () {
      writeSet(1920, 1080, 2);
      File('${tmp.path}/03_scan_results.png')
          .writeAsBytesSync(fakePng(1366, 767, 2));
      final problems = windowsAssetProblems(tmp.path);
      expect(problems.any((p) => p.contains('1366x767, below')), isTrue,
          reason: '$problems');
    });

    test('an alpha channel and a mixed size are flagged', () {
      writeSet(1920, 1080, 6);
      File('${tmp.path}/07_help.png').writeAsBytesSync(fakePng(1533, 800, 6));
      final problems = windowsAssetProblems(tmp.path);
      expect(problems.where((p) => p.contains('alpha channel')).length, 7);
      expect(problems.any((p) => p.contains('mixes sizes')), isTrue);
    });

    test('a file that is not a PNG fails', () {
      writeSet(1920, 1080, 2);
      File('${tmp.path}/01_choose_provider.png')
          .writeAsBytesSync(List<int>.filled(40, 0xFF));
      expect(() => windowsAssetProblems(tmp.path), throwsA(isA<TestFailure>()));
    });
  });
}
