/// Shared PNG header reader for the store listing gates (F386, Sprint 88):
/// `play_listing_assets_test`, `ios_listing_assets_test` and
/// `windows_listing_assets_test` all call this one reader (it was copied into
/// two gates before).
///
/// Reads width, height and color type from the IHDR chunk, after checking the
/// 8-byte PNG signature and that IHDR is the first chunk. A file that is not a
/// PNG (a JPEG saved with a .png name, a truncated file) fails here with its
/// path, instead of producing nonsense sizes.
///
/// What this does NOT catch: a PNG whose pixel data is corrupt after a valid
/// header, and an alpha channel added through a tRNS chunk on a color type 2
/// image (the store tools we use never write one).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const List<int> _pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

typedef PngHeader = ({int width, int height, int colorType});

/// Color type 6 (RGBA) and 4 (gray plus alpha) carry an alpha channel, which
/// Play and the App Store reject on listing images.
bool pngHasAlpha(PngHeader h) => h.colorType == 6 || h.colorType == 4;

PngHeader readPngHeader(File file) {
  final bytes = file.readAsBytesSync();
  expect(bytes.length, greaterThan(26),
      reason: '${file.path} is too small to be a valid PNG');
  for (var i = 0; i < _pngSignature.length; i++) {
    expect(bytes[i], _pngSignature[i],
        reason: '${file.path} does not start with the PNG signature');
  }
  expect(String.fromCharCodes(bytes.sublist(12, 16)), 'IHDR',
      reason: '${file.path} has no IHDR chunk first');
  final width = bytes[16] << 24 | bytes[17] << 16 | bytes[18] << 8 | bytes[19];
  final height = bytes[20] << 24 | bytes[21] << 16 | bytes[22] << 8 | bytes[23];
  return (width: width, height: height, colorType: bytes[25]);
}
