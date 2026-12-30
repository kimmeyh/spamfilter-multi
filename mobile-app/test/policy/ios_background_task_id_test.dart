/// F67c (Sprint 88): the ONE iOS BGTaskScheduler identifier must be the same in
/// Info.plist (BGTaskSchedulerPermittedIdentifiers), AppDelegate.swift (the
/// launch handler) and Dart (`kIosScanTaskIdentifier`, the submit). A mismatch
/// fails only on a device: BGTaskScheduler refuses an unpermitted identifier,
/// and a submit for an identifier with no handler is never run.
///
/// What this does NOT catch: a launch handler registered after
/// didFinishLaunching returns (an order rule; the AppDelegate comment and the
/// device log cover it).
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_email_spam_filter/core/services/background_scan_scheduler.dart';

void main() {
  test('Info.plist, AppDelegate and Dart name the same one identifier', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final block = RegExp(
            r'<key>BGTaskSchedulerPermittedIdentifiers</key>\s*<array>(.*?)</array>',
            dotAll: true)
        .firstMatch(plist);
    expect(block, isNotNull, reason: 'Info.plist must permit the task');
    final permitted = RegExp(r'<string>([^<]+)</string>')
        .allMatches(block!.group(1)!)
        .map((m) => m.group(1))
        .toList();
    expect(permitted, [kIosScanTaskIdentifier],
        reason: 'exactly one identifier: ADR-0050 Exception 1, one task');

    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final id = RegExp(r'backgroundScanTaskIdentifier = "([^"]+)"')
        .firstMatch(swift)
        ?.group(1);
    expect(id, kIosScanTaskIdentifier);
  });

  test('AppDelegate registers the plugin registrant for the headless engine',
      () {
    // Without it the background isolate has no sqflite or secure storage
    // (workmanager_apple 0.9.11 BackgroundWorker.swift:159-173).
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final callback = swift.indexOf('WorkmanagerPlugin.setPluginRegistrantCallback');
    final handlers = swift.indexOf('WorkmanagerPlugin.registerLaunchHandlers()');
    final periodic = swift.indexOf('WorkmanagerPlugin.registerPeriodicTask(');
    expect(callback, greaterThan(-1));
    expect(handlers, greaterThan(-1));
    expect(periodic, greaterThan(handlers),
        reason: 'F67c R-3: the persisted handler first, then the first-run one');
  });
}
