import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// The one BGTaskScheduler identifier. It must equal the entry in
  /// Info.plist BGTaskSchedulerPermittedIdentifiers and `kIosScanTaskIdentifier`
  /// in lib/core/services/background_scan_scheduler.dart (checked by
  /// test/policy/ios_background_task_id_test.dart). F67c (Sprint 88): one task
  /// runs every account's background scan, one account per run (ADR-0050
  /// Exception 1).
  private static let backgroundScanTaskIdentifier = "com.myemailspamfilter.backgroundscan"

  /// F67c R-7 (Sprint 88): Settings > Background reads Background App Refresh
  /// and opens the app's own page in the Settings app through this channel.
  private static let backgroundChannelName = "com.myemailspamfilter/ios_background"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications 22.3.2 README "iOS setup > General setup"
    // (README.md:473-482): show notifications through the plugin's delegate.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate

    // F67c R-2: a background run starts a headless Flutter engine
    // (workmanager_apple 0.9.11 BackgroundWorker.swift:159-173). Without this
    // callback that engine has no plugins, so sqflite, secure storage and
    // notifications fail in the background isolate.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    // workmanager_apple 0.9.11: register the BGTaskScheduler launch handler
    // before didFinishLaunching returns. An app on the UIScene lifecycle (this
    // one) must call registerLaunchHandlers() itself, because Flutter registers
    // plugins after this method returns (WorkmanagerPlugin.swift:915-927).
    //
    // F67c R-3: ORDER MATTERS. The handler keeps the earliest begin it was
    // registered with and resubmits with it before every run
    // (WorkmanagerPlugin.swift:880-901, :514), and a handler is registered
    // only once per launch (:884-887). registerLaunchHandlers() first
    // registers it with the earliest begin the app last scheduled (persisted
    // by the plugin); registerPeriodicTask then registers it only on the first
    // launch after install, when nothing is persisted. registerPeriodicTask
    // also persists NO earliest begin (:712-715), so the Dart side rewrites it:
    // at every app start (main.dart, IosSchedulerAdapter.ensureScheduled) and
    // as the worker's first action in every run.
    WorkmanagerPlugin.registerLaunchHandlers()
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: AppDelegate.backgroundScanTaskIdentifier)

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "MyEmailSpamFilterBackgroundRefresh")
    else { return }
    let channel = FlutterMethodChannel(
      name: AppDelegate.backgroundChannelName,
      binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "backgroundRefreshStatus":
        // UIApplication.backgroundRefreshStatus: available, denied (the user
        // turned it off for the app or for every app), restricted (Low Power
        // Mode or a device policy).
        switch UIApplication.shared.backgroundRefreshStatus {
        case .available: result("available")
        case .denied: result("denied")
        case .restricted: result("restricted")
        @unknown default: result("unknown")
        }
      case "openAppSettings":
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
