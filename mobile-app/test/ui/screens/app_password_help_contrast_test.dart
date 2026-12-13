/// F374 (Sprint 87): the Gmail App Password help panel must be readable in BOTH
/// themes, measured against WCAG 2.1 AA (4.5:1) rather than judged by eye.
///
/// **The defect.** Harold, from his S24+ in dark mode: light gray step text on
/// a cream panel. The panel pinned `Colors.orange.shade50` while the prerequisite
/// and step text set no color, so it inherited the theme's light `onSurface`.
/// The F210 gate (`test/policy/text_contrast_test.dart`) missed it because the
/// colorless `TextStyle`s lived in helper methods far below the surface.
///
/// **What this test does.** It pumps the real `AppPasswordInstructions` widget
/// (the panel the Account Setup screen shows for Gmail IMAP), expands it, and for
/// EVERY `Text` finds the resolved foreground color (the `TextSpan` tree
/// resolved against the inherited style) and the background (the nearest
/// ancestor `Container` / `DecoratedBox` with a solid color, else the scaffold
/// color). It then calls the shared `contrastRatio`.
///
/// **Numbered step circles** are held to 4.5:1 like every other text. Their
/// former white-on-`orange.shade700` measured 2.70:1; the circles now use the
/// theme's `primary` / `onPrimary` pair (F374 AC-1).
///
/// **What this test does NOT catch:** (1) a background painted by something
/// other than a solid `Container`/`DecoratedBox` color (a gradient, an image, a
/// `Material` color) is read as the scaffold color; (2) it measures only the
/// Material 3 `ThemeData.light()` / `ThemeData.dark()` and the app's own
/// `AppTheme` schemes, so a future custom theme is not covered; (3) it does not
/// look at the rendered pixels, so a clipped or overlapped line passes; (4)
/// text size and font weight are not weighed, every `Text` is held to the
/// stricter 4.5:1 tier.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_email_spam_filter/ui/theme/app_theme.dart';
import 'package:my_email_spam_filter/ui/widgets/app_password_instructions.dart';

import '../../helpers/contrast.dart';

class _Measured {
  _Measured(this.text, this.fg, this.bg, this.isDigit);
  final String text;
  final Color fg;
  final Color bg;
  final bool isDigit;
  double get ratio => contrastRatio(fg, bg);
}

/// Resolved foreground colors for every non-empty text leaf of [span].
List<MapEntry<String, Color?>> _leaves(InlineSpan span, Color? inherited) {
  final out = <MapEntry<String, Color?>>[];
  if (span is TextSpan) {
    final c = span.style?.color ?? inherited;
    final t = span.text;
    if (t != null && t.trim().isNotEmpty) out.add(MapEntry(t, c));
    for (final child in span.children ?? const <InlineSpan>[]) {
      out.addAll(_leaves(child, c));
    }
  }
  return out;
}

Color _backgroundOf(WidgetTester tester, Element e, Color fallback) {
  Color? found;
  e.visitAncestorElements((a) {
    final w = a.widget;
    Decoration? d;
    Color? c;
    if (w is Container) {
      d = w.decoration;
      c = w.color;
    } else if (w is DecoratedBox) {
      d = w.decoration;
    }
    if (d is BoxDecoration && d.color != null) {
      found = d.color;
      return false;
    }
    if (c != null) {
      found = c;
      return false;
    }
    return true;
  });
  return found ?? fallback;
}

Future<List<_Measured>> _pumpAndMeasure(
    WidgetTester tester, ThemeData theme) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MaterialApp(
    theme: theme,
    home: const Scaffold(
      body: SingleChildScrollView(child: AppPasswordInstructions()),
    ),
  ));
  // Expand the panel: the content is not built until the tile is open.
  await tester.tap(find.text('How to create a Gmail App Password'));
  await tester.pumpAndSettle();

  final fallback = theme.scaffoldBackgroundColor;
  final out = <_Measured>[];
  for (final el in find.byType(Text).evaluate()) {
    final t = el.widget as Text;
    final richFinder = find.descendant(
        of: find.byWidget(t), matching: find.byType(RichText));
    final rich = tester.widget<RichText>(richFinder.first);
    final bg = _backgroundOf(tester, el, fallback);
    final isDigit = RegExp(r'^\d$').hasMatch((t.data ?? '').trim());
    for (final leaf in _leaves(rich.text, null)) {
      final fg = leaf.value ?? theme.colorScheme.onSurface;
      out.add(_Measured(leaf.key, fg, bg, isDigit));
    }
  }
  return out;
}

void main() {
  /// Text widgets in the expanded panel: 1 title + 2 headings + 2 prerequisite
  /// items x (bullet + text) + 8 steps x (digit + text) + 2 links + 1 warning.
  /// A render that loses the panel (collapsed, or the widget missing) measures
  /// zero and must fail here, never pass vacuously.
  const expectedTexts = 26;

  final themes = <String, ThemeData>{
    'ThemeData.dark()': ThemeData.dark(),
    'ThemeData.light()': ThemeData.light(),
    'AppTheme.darkTheme': AppTheme.darkTheme,
    'AppTheme.lightTheme': AppTheme.lightTheme,
  };

  for (final entry in themes.entries) {
    testWidgets('every text in the App Password panel is readable in '
        '${entry.key}', (tester) async {
      final measured = await _pumpAndMeasure(tester, entry.value);

      // Non-vacuity: every Text was reached and measured.
      // 26 Text widgets give 27 leaves: step 4 has a prefix leaf and a suffix
      // leaf. An exact count fails on a lost panel AND on a silently added
      // line that nobody measured.
      expect(measured.length, expectedTexts + 1,
          reason: 'the expanded panel has $expectedTexts Text widgets (27 '
              'text leaves); ${measured.length} were measured, so the panel '
              'did not render as expected');

      final report = StringBuffer();
      for (final m in measured) {
        report.writeln('  ${m.ratio.toStringAsFixed(2)}:1  '
            '${m.isDigit ? "[digit] " : ""}"${m.text.trim()}"');
      }
      // ignore: avoid_print
      print('--- ${entry.key} ---\n$report');

      final failing = measured
          .where((m) => m.ratio < 4.5)
          .map((m) => '${m.ratio.toStringAsFixed(2)}:1 "${m.text.trim()}"')
          .toList();
      expect(failing, isEmpty,
          reason: 'text below WCAG AA 4.5:1 in ${entry.key}');

      // Non-vacuity for the circles: all eight digits were measured above.
      final digits = measured.where((m) => m.isDigit).toList();
      expect(digits.length, 8, reason: 'eight numbered step circles');
    });
  }

  test('the measurement flags the F374 defect pairing', () {
    // Proves the ratio check can detect the original pairing: dark-theme
    // onSurface text on the cream orange.shade50 panel.
    final text = ThemeData.dark().colorScheme.onSurface;
    final ratio = contrastRatio(text, Colors.orange.shade50);
    expect(ratio, lessThan(4.5));
  });
}
