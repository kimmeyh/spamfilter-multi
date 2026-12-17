import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// F384 (Sprint 88): the app uses file_picker for documents and folders only.
/// A media `FileType` (image, video, audio, media) would open the photo
/// library, and on iOS it needs the photo-library purpose string that F384
/// removed from Info.plist (`platform_permissions_test.dart` holds that set
/// empty). This gate fails on any media `FileType` in lib/.
///
/// What this does NOT catch: a media pick made through another package, or
/// a `FileType` value reached through a variable whose name hides it
/// (`FileType.values[i]`); the scan reads `FileType.<name>` text only.
const Set<String> mediaFileTypes = {'image', 'video', 'audio', 'media'};

final RegExp _fileTypeUse = RegExp(r'\bFileType\.([a-zA-Z]+)\b');

/// Media `FileType` uses in [files], as "path:line FileType.x". Comment lines
/// are skipped, so a doc comment that names a type does not fail the gate.
List<String> mediaUses(Iterable<File> files) {
  final out = <String>[];
  for (final f in files) {
    final lines = f.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trimLeft();
      if (line.startsWith('//')) continue;
      for (final m in _fileTypeUse.allMatches(line)) {
        if (mediaFileTypes.contains(m.group(1))) {
          out.add('${f.path}:${i + 1} FileType.${m.group(1)}');
        }
      }
    }
  }
  return out;
}

void main() {
  test('no media FileType in lib/', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    // Empty-input guard: a scan of nothing passes for the wrong reason.
    expect(files.length, greaterThan(100),
        reason: 'read ${files.length} Dart files under lib/; expected the whole app');
    // ignore: avoid_print
    print('file_picker_media_test: read ${files.length} files under lib/');
    expect(mediaUses(files), isEmpty);
  });

  test('the scan finds a media FileType and skips comments (probe)', () {
    final dir = Directory.systemTemp.createTempSync('f384_media_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final probe = File('${dir.path}/probe.dart')
      ..writeAsStringSync('// FileType.image in a comment\n'
          'final a = FileType.any;\n'
          'final b = FileType.image;\n');
    expect(mediaUses([probe]), ['${probe.path}:3 FileType.image']);
    final clean = File('${dir.path}/clean.dart')
      ..writeAsStringSync('final a = FileType.custom;\n');
    expect(mediaUses([clean]), isEmpty,
        reason: 'a file with no media FileType passes');
  });
}
