/// Sprint 74 Manual Validation (Harold Q5): every YAML export on Android
/// failed with "Bytes are required on Android & iOS when saving a file" --
/// file_picker 8.3.7's `saveFile` REQUIRED the bytes on Android and iOS.
///
/// Sprint 88 F384: since file_picker 12.0.0 `saveFile` requires the bytes on
/// EVERY platform and writes the file itself, returning a Uri. These tests
/// drive [saveYamlExport] with a recording fake of that dialog.
///
/// Sprint 75 (Harold Q5 at Manual Validation): the dialog OPENS in the export
/// folder (Settings > General, else the platform default).
///
/// What they do NOT catch: the real save dialogs (the platform channel, SAF,
/// the Windows COM dialog and whether the OS honors the starting folder), and
/// whether the plugin really writes the bytes -- read from its source
/// (`windows_file_picker` 2.2.0 `file_picker_windows.dart:293-296`) and checked
/// by hand on Windows and the device.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:my_email_spam_filter/core/services/export_directories.dart';
import 'package:my_email_spam_filter/core/storage/settings_store.dart';
import 'package:my_email_spam_filter/ui/screens/yaml_import_export_screen.dart';

class _BrokenSettings extends SettingsStore {
  @override
  Future<String?> getCsvExportDirectory() async =>
      throw StateError('no database');
}

/// Records one call of the save dialog and returns [returns].
class _RecordingSave {
  _RecordingSave(this.returns);

  final Uri? returns;
  Uint8List? bytes;
  String? fileName;
  String? initialDirectory;
  List<String>? windowsExtensions;
  List<String>? darwinExtensions;
  int calls = 0;

  Future<Uri?> call({
    required String fileName,
    required Uint8List bytes,
    String? dialogTitle,
    String? initialDirectory,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
  }) async {
    calls++;
    this.bytes = bytes;
    this.fileName = fileName;
    this.initialDirectory = initialDirectory;
    windowsExtensions = windowsOptions.saveExtensions;
    darwinExtensions = darwinOptions.saveExtensions;
    return returns;
  }
}

void main() {
  const yaml = "rules:\n  - name: 'x'\n";

  Future<String?> run(_RecordingSave save, {String? start}) => saveYamlExport(
        save: save.call,
        dialogTitle: 't',
        fileName: 'rules.yaml',
        yaml: yaml,
        initialDirectory: start,
      );

  test('the rendered YAML goes TO the dialog as bytes, byte for byte',
      () async {
    final save = _RecordingSave(Uri.file(r'C:\Users\x\Downloads\rules.yaml',
        windows: true));
    await run(save);
    expect(save.calls, 1);
    expect(save.bytes, isNotNull,
        reason: 'without bytes file_picker throws -- the Fold8 bug');
    expect(utf8.decode(save.bytes!), yaml);
    expect(save.fileName, 'rules.yaml');
  });

  test('Windows and Apple dialogs offer the YAML extensions', () async {
    final save = _RecordingSave(null);
    await run(save);
    expect(save.windowsExtensions, ['yaml', 'yml']);
    expect(save.darwinExtensions, ['yaml', 'yml']);
  });

  test('a file: URI is shown as a file path', () async {
    final result = await run(_RecordingSave(
        Uri.file(r'C:\Users\x\Downloads\rules.yaml', windows: true)));
    expect(result, isNotNull);
    expect(result!.toLowerCase(), contains('downloads'));
    expect(result, isNot(startsWith('file:')));
  });

  test('a content: URI (Android) is shown as the URI text', () async {
    const uri = 'content://com.android.externalstorage.documents/document/'
        'primary%3ADocuments%2Frules.yaml';
    final result = await run(_RecordingSave(Uri.parse(uri)));
    expect(result, uri);
  });

  test('a cancelled dialog returns null', () async {
    expect(await run(_RecordingSave(null)), isNull);
  });

  group('Sprint 75: the dialog opens in the export folder', () {
    test('the starting folder reaches the dialog', () async {
      final save = _RecordingSave(null);
      await run(save, start: 'START');
      expect(save.initialDirectory, 'START');
    });

    test('Android: a shared-storage path becomes the document URI the save '
        'dialog takes', () {
      expect(
          ExportDirectories.androidDocumentUri('/storage/emulated/0/Documents'),
          'content://com.android.externalstorage.documents/document/'
          'primary%3ADocuments');
      expect(
          ExportDirectories.androidDocumentUri(
              '/storage/emulated/0/Documents/Spam Exports/'),
          'content://com.android.externalstorage.documents/document/'
          'primary%3ADocuments%2FSpam%20Exports');
      expect(ExportDirectories.androidDocumentUri('/storage/emulated/0'),
          'content://com.android.externalstorage.documents/document/primary%3A');
    });

    test('Android: anything else gives NO hint rather than a guessed URI', () {
      for (final p in [
        '/storage/emulated/10/Documents', // another user / work profile
        '/storage/emulated/01/Documents', // not the primary root
        '/data/user/0/com.myemailspamfilter/files',
        'C:\\Users\\x\\Downloads',
      ]) {
        expect(ExportDirectories.androidDocumentUri(p), isNull, reason: p);
      }
    });

    test('saveDialogStart falls back to the platform default and never throws '
        'when the setting cannot be read', () async {
      final dir = Directory.systemTemp.createTempSync('s75_q5_');
      addTearDown(() {
        ExportDirectories.overrideDefaultForTest(null);
        ExportDirectories.debugWritableOverride = null;
        dir.deleteSync(recursive: true);
      });
      ExportDirectories.overrideDefaultForTest(dir.path);
      ExportDirectories.debugWritableOverride = true;
      final start = await ExportDirectories.saveDialogStart(
          settingsStore: _BrokenSettings());
      // The test host is Windows or Linux (CI): a filesystem path.
      expect(start, p.join(dir.path, ExportDirectories.appFolderName));
    });

    test('both export buttons pass the export folder (source gate)', () {
      final src = File('lib/ui/screens/yaml_import_export_screen.dart')
          .readAsStringSync();
      expect(
          'initialDirectory: await ExportDirectories.saveDialogStart(),'
              .allMatches(src)
              .length,
          2);
    });
  });
}
