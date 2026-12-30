import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

/// F367 (Sprint 87, Harold q20 = 1): platform permission gate. A new Windows MSIX capability or a new iPhone
/// usage-description key is a new permission the user is asked to grant, so it must be a deliberate, reviewed
/// change rather than a side effect of a plugin upgrade.
///
/// (a) Windows: `msix_config.capabilities` in pubspec.yaml must equal the allowed set below.
/// (b) iPhone: ios/Runner/Info.plist must hold no `NS*UsageDescription` key outside the allowed set below
///     The app requests no iOS usage permission. Sprint 87 allowed the camera and photo library keys only
///     because Apple's upload scan (ITMS-90683) required them for file_picker 8.3.7's compiled media code (Harold
///     q22 = 1, 2026-12-10). Sprint 88 F384 (q37 = a): file_picker 13.6.3 (file_picker_darwin 2.7.1) references
///     only PHPickerViewController (`IOSFilePickerHandler.swift:11,161,333`), so both keys are removed and the set
///     is empty. If Apple's TestFlight upload raises ITMS-90683 again, F384 R-4 restores them here.
///
/// Adding a capability or key is a two-step change: update the allowed set here, and get Harold's approval
/// first (this test is the approval record). Platform paths: the MSIX capabilities apply to the Windows build
/// only (ADR-0042 declared exception: the Windows check is the msix_config key, the Android equivalent is
/// scripts/verify-aab-play-requirements.py); the usage keys apply to the iPhone build only (iOS is not yet
/// shipped, ADR-0050).
///
/// What this does NOT catch: a capability or usage key that is supplied by a plugin's own manifest or Info.plist
/// fragment (only the app's own files are read here); a capability written under another YAML key; Android
/// permissions (covered by the AAB check); an entitlements file; a change that is reviewed but not recorded
/// in the allowed sets (the sets are the record, so only an edit to this file passes that change).
const Set<String> allowedWindowsCapabilities = {
  'internetClient',
  'internetClientServer',
  'privateNetworkClientServer',
};

const Set<String> allowedIosUsageDescriptionKeys = <String>{};

void main() {
  group('Windows MSIX capabilities (pubspec.yaml msix_config)', () {
    test('capabilities equal the allowed set', () {
      final doc = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
      final msixConfig = doc['msix_config'];
      expect(msixConfig, isA<YamlMap>(),
          reason: 'msix_config is missing from pubspec.yaml; the read is empty, so the gate cannot pass.');
      final raw = (msixConfig as YamlMap)['capabilities'];
      expect(raw, isA<String>(),
          reason: 'msix_config.capabilities is missing or not a string; the read is empty, so the gate cannot pass.');
      final declared = (raw as String)
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
      expect(declared, isNotEmpty,
          reason: 'msix_config.capabilities holds no capability names; the read is empty.');
      final added = declared.difference(allowedWindowsCapabilities);
      final missing = allowedWindowsCapabilities.difference(declared);
      expect(added, isEmpty,
          reason: 'Capability not in the allowed set: ${added.join(', ')}. Requesting a new Windows capability '
              'needs Harold approval and an update to allowedWindowsCapabilities in this file.');
      expect(missing, isEmpty,
          reason: 'Allowed capability no longer declared: ${missing.join(', ')}. Update '
              'allowedWindowsCapabilities in this file if the removal was intended.');
    });
  });

  group('iPhone Info.plist usage-description keys', () {
    test('no NS*UsageDescription key outside the allowed set', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<dict>'),
          reason: 'ios/Runner/Info.plist did not read as a property list; the read is empty, so the gate cannot pass.');
      final keys = RegExp(r'<key>(NS[A-Za-z]*UsageDescription)</key>')
          .allMatches(plist)
          .map((m) => m.group(1)!)
          .toSet();
      final offending = keys.difference(allowedIosUsageDescriptionKeys);
      expect(offending, isEmpty,
          reason: 'Usage-description key not in the allowed set: ${offending.join(', ')}. Adding an iPhone '
              'permission prompt needs Harold approval and an update to allowedIosUsageDescriptionKeys.');
    });

    // Sprint 88 Task 5 (Harold, 2026-12-30): the app uses only the encryption
    // the OS provides (HTTPS / TLS for IMAP and OAuth), so the export-compliance
    // answer is "No". Declaring it here stops every TestFlight build waiting at
    // "Missing Compliance" for the question to be answered by hand.
    // What this does NOT catch: a later change that adds non-exempt
    // encryption; the declaration would then be false and must be revisited.
    test('ITSAppUsesNonExemptEncryption is declared false', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(
          RegExp(r'<key>ITSAppUsesNonExemptEncryption</key>\s*<false\s*/>')
              .hasMatch(plist),
          isTrue,
          reason: 'ios/Runner/Info.plist must declare ITSAppUsesNonExemptEncryption as <false/> '
              '(Harold, 2026-12-30); without it each TestFlight build stops at Missing Compliance.');
    });
  });
}
