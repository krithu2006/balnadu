import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private var worldClock: FlutterMethodChannel?

  @objc private func timeChanged(_ notification: Notification) {
    worldClock?.invokeMethod("changed", arguments: nil)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    for name in [UIApplication.significantTimeChangeNotification, NSNotification.Name.NSSystemTimeZoneDidChange] {
      NotificationCenter.default.addObserver(self, selector: #selector(timeChanged(_:)), name: name, object: nil)
    }
    worldClock = FlutterMethodChannel(name: "balnadu/world_clock",
                                      binaryMessenger: engineBridge.applicationRegistrar.messenger())
  }
}
