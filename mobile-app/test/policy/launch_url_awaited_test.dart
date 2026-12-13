/// Copilot (PR #590, Sprint 87; PR #317 before it): `launchUrl` returns a
/// Future and can throw when no app handles the link. A fire-and-forget call
/// (`onTap: () => launchUrl(...)`) leaves an unhandled async error and shows
/// the user nothing. Every call in `lib/` must be awaited.
///
/// What this test does NOT catch: an awaited call with no try/catch around it,
/// or a call through a variable (`final f = launchUrl; f(uri)`).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every launchUrl call in lib/ is awaited', () {
    final bad = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!RegExp(r'\blaunchUrl\(').hasMatch(line)) continue;
        if (line.trimLeft().startsWith('//')) continue;
        if (RegExp(r'await\s+launchUrl\(').hasMatch(line)) continue;
        bad.add('${entity.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(bad, isEmpty,
        reason: 'await launchUrl inside try/catch and tell the user when it '
            'fails (help_screen.dart is the model)');
  });
}
