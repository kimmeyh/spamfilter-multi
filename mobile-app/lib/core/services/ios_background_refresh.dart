/// F67c R-7 (Sprint 88): iOS Background App Refresh, read through the
/// `com.myemailspamfilter/ios_background` channel in `AppDelegate.swift`.
///
/// ADR-0042 declared exception: iOS only
/// (`PlatformCapabilities.hasBackgroundRefreshSetting`). When Background App
/// Refresh is off, iOS never starts the background task, so every background
/// scan silently stops; Settings > Background says so.
library;

import 'package:flutter/services.dart';
import 'package:logger/logger.dart';

/// `UIApplication.backgroundRefreshStatus`, plus [couldNotCheck] for a failed
/// read.
enum IosBackgroundRefreshStatus {
  /// On: iOS may start background runs.
  available,

  /// Off for this app, or for every app (Settings > General > Background App
  /// Refresh). The user can turn it on.
  denied,

  /// Not allowed on this device (UIBackgroundRefreshStatus.restricted, for
  /// example a device restriction). Whether Low Power Mode reports this value
  /// is not stated in Apple's pages read 2026-12-30 (5.1.2 F12), so the user
  /// text does not name it.
  restricted,

  /// iOS returned a value this build does not know.
  unknown,

  /// The read failed (no channel, a platform error).
  couldNotCheck,
}

class IosBackgroundRefresh {
  IosBackgroundRefresh._();

  static const MethodChannel _channel =
      MethodChannel('com.myemailspamfilter/ios_background');

  static final Logger _logger = Logger();

  /// The current status. Never throws: a failed read is [couldNotCheck].
  static Future<IosBackgroundRefreshStatus> status() async {
    try {
      final value = await _channel.invokeMethod<String>('backgroundRefreshStatus');
      return switch (value) {
        'available' => IosBackgroundRefreshStatus.available,
        'denied' => IosBackgroundRefreshStatus.denied,
        'restricted' => IosBackgroundRefreshStatus.restricted,
        _ => IosBackgroundRefreshStatus.unknown,
      };
    } catch (e) {
      _logger.w('Background App Refresh status could not be read: $e');
      return IosBackgroundRefreshStatus.couldNotCheck;
    }
  }

  /// Opens this app's page in the Settings app. False when it did not open.
  static Future<bool> openAppSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
    } catch (e) {
      _logger.w('Could not open the Settings app: $e');
      return false;
    }
  }
}
