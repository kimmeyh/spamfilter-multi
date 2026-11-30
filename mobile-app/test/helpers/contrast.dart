import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared WCAG 2.1 contrast helper (F374, Sprint 87; moved from
/// `test/unit/ui/account_header_contrast_test.dart`, where F195 wrote it).
///
/// Implemented locally rather than pulled from a package: it is a dozen lines
/// of a fixed, published formula, and a dependency for that is a worse trade.
/// Both the F195 account-header test and the F374 App Password panel test call
/// this one copy.
double _luminance(Color c) {
  double channel(double v) {
    final s = v / 255.0;
    return s <= 0.03928
        ? s / 12.92
        : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel((c.r * 255).roundToDouble()) +
      0.7152 * channel((c.g * 255).roundToDouble()) +
      0.0722 * channel((c.b * 255).roundToDouble());
}

/// WCAG 2.1 contrast ratio between [a] and [b], from 1.0 to 21.0. Both colors
/// are treated as opaque.
double contrastRatio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
