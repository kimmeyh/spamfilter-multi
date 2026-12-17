import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/png_header.dart';
import 'section_scope.dart';

/// F67d T-2 App Store listing gate (Sprint 88, Issue #607). The iOS twin of
/// `play_listing_assets_test.dart`.
///
/// What it protects: App Store Connect rejects over-length fields at entry,
/// and a screenshot of the wrong size or with an alpha channel at upload.
/// Each limit below is Apple's, read 2026-12-16 (URLs in
/// `docs/store-assets/ios/LISTING_COPY.md`). Counts are MEASURED from the
/// blockquoted copy, never read from prose.
///
/// Screenshots are Harold's to capture (Task 6), so a missing one prints a
/// PENDING line naming it; a present one is checked strictly. When NO
/// screenshot of a required size exists, the gate prints PENDING rather than
/// passing silently (the card's empty-input DoD).
///
/// What this does NOT catch: whether a claim in the copy is true beyond the
/// provider names (checked below), how Apple judges the App Privacy answer,
/// and whether the review notes' Demo Mode path still works (rehearsed in
/// Phase 5.1.9).
void main() {
  final listingCopy = File('../docs/store-assets/ios/LISTING_COPY.md');
  final appPrivacy = File('../docs/store-assets/ios/APP_PRIVACY.md');
  const assetDir = '../docs/store-assets/ios';

  String quoted(String header) {
    final section = sectionFrom(listingCopy.readAsStringSync(), header);
    expect(section, isNotNull,
        reason: 'LISTING_COPY.md must contain "$header" -- if it was renamed, '
            'update this gate rather than deleting it');
    final text = section!
        .split('\n')
        .where((l) => l.trimLeft().startsWith('>'))
        .map((l) => l.replaceFirst(RegExp(r'^\s*>\s?'), ''))
        .join('\n')
        .trim();
    expect(text, isNotEmpty, reason: 'the copy under "$header" must be '
        'blockquoted so the submitted text is unambiguous');
    return text;
  }

  /// A store text field joins wrapped lines with a space and keeps blank-line
  /// paragraph breaks as one newline.
  String asEntered(String block) => block
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.split('\n').map((l) => l.trim()).join(' '))
      .join('\n');

  test('the listing copy and App Privacy answers exist', () {
    expect(listingCopy.existsSync(), isTrue);
    expect(appPrivacy.existsSync(), isTrue);
  });

  test('every limited field is within Apple\'s limit', () {
    final name = asEntered(quoted('## App name'));
    expect(name.length, inInclusiveRange(2, 30), reason: 'name: "$name"');
    final subtitle = asEntered(quoted('## Subtitle'));
    expect(subtitle.length, lessThanOrEqualTo(30),
        reason: 'subtitle ${subtitle.length}: "$subtitle"');
    final promo = asEntered(quoted('## Promotional text'));
    expect(promo.length, lessThanOrEqualTo(170),
        reason: 'promotional text measured ${promo.length}');
    final description = asEntered(quoted('## Description'));
    expect(description.length, lessThanOrEqualTo(4000),
        reason: 'description measured ${description.length}');
    expect(RegExp(r'<[a-zA-Z/][^>]*>').hasMatch(description), isFalse,
        reason: 'Apple: "HTML format isn\'t supported" in the description');
    final notes = asEntered(quoted('## App Review notes'));
    expect(utf8.encode(notes).length, lessThanOrEqualTo(4000),
        reason: 'review notes are limited to 4000 BYTES');
  });

  test('keywords fit 100 bytes, each more than two characters', () {
    final keywords = asEntered(quoted('## Keywords'));
    expect(utf8.encode(keywords).length, lessThanOrEqualTo(100),
        reason: 'keywords measured ${utf8.encode(keywords).length} bytes');
    for (final k in keywords.split(',')) {
      expect(k.trim().length, greaterThan(2), reason: 'keyword "$k"');
      expect(k, k.trim(), reason: 'no spaces around commas: "$k"');
    }
  });

  test('the listing names only providers the provider screen offers', () {
    // The same class the Play gate guards (Sprint 66): a provider named in
    // the copy must be phase 1 in the registry, which is what
    // platform_selection_screen.dart shows as selectable.
    final registry =
        File('lib/adapters/email_providers/platform_registry.dart')
            .readAsStringSync();
    final entries = RegExp(
      r"id:\s*'([^']+)',\s*displayName:\s*'([^']+)',\s*phase:\s*(\d+)",
    ).allMatches(registry).toList();
    expect(entries, isNotEmpty);
    final notConnectable = <String>{
      for (final m in entries)
        if (int.parse(m.group(3)!) > 1) m.group(2)!.split(' ').first,
    };
    final copy =
        '${quoted('## Description')}\n${quoted('## Promotional text')}';
    for (final name in notConnectable) {
      expect(copy.contains(name), isFalse,
          reason: '"$name" is not selectable on the provider screen');
    }
    expect(copy.contains('Outlook'), isFalse,
        reason: 'Outlook is unimplemented (outlook_adapter.dart)');
    // F386 (Sprint 88): and the reverse -- every provider the screen offers
    // is named ("Custom IMAP Server" is checked as "IMAP"). The Play and
    // Windows copy named two of five providers with every gate green.
    // What this does NOT catch: a misleading sentence around the name.
    final description = quoted('## Description');
    final missing = <String>[];
    for (final m in entries) {
      if (int.parse(m.group(3)!) != 1) continue;
      final word = m.group(2)!.split(' ').first;
      if (!description.contains(word == 'Custom' ? 'IMAP' : word)) {
        missing.add(m.group(2)!);
      }
    }
    expect(missing, isEmpty,
        reason: 'the description does not name $missing, which the provider '
            'screen offers');
  });

  test('screenshots are correct when present, and named when not', () {
    // iPhone medium Dynamic Island (required), large Dynamic Island (avoids
    // the 6.5-inch requirement), and iPad 13-inch, portrait.
    const iphoneSizes = {
      (1179, 2556), (1206, 2622), // medium Dynamic Island
      (1260, 2736), (1290, 2796), (1320, 2868), // large Dynamic Island
      (1284, 2778), (1242, 2688), // 6.5-inch Face ID
    };
    const ipadSizes = {(2064, 2752), (2048, 2732)};
    const subjects = [
      '01_choose_provider',
      '02_scan_results',
      '03_review_no_rule',
      '04_manage_rules',
      '05_background_scan',
    ];
    final pending = <String>[];
    for (final (device, sizes) in [
      ('iphone', iphoneSizes),
      ('ipad', ipadSizes),
    ]) {
      var present = 0;
      for (final s in subjects) {
        final f = File('$assetDir/${device}_$s.png');
        if (!f.existsSync()) {
          pending.add(f.path);
          continue;
        }
        present++;
        final h = readPngHeader(f);
        expect(sizes.contains((h.width, h.height)), isTrue,
            reason: '${f.path} is ${h.width}x${h.height}, not an Apple '
                '$device size');
        expect(pngHasAlpha(h), isFalse,
            reason: '${f.path} has an alpha channel; Apple rejects it');
      }
      if (present == 0) {
        // ignore: avoid_print
        print('PENDING: no $device screenshot yet -- the App Store needs at '
            'least one (Task 6, F386).');
      }
    }
    if (pending.isNotEmpty) {
      // ignore: avoid_print
      print('PENDING App Store screenshots (Task 6):');
      for (final p in pending) {
        // ignore: avoid_print
        print('  - $p');
      }
    }
  });
}
