import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  /// With the menu bar icon on, closing the window keeps the app in the
  /// menu bar (PRD_v18 section 5); otherwise closing the window quits.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    !MacBridge.shared.menuBar.isEnabled
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    true
  }

  /// Dock icon clicked with no window open.
  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool)
    -> Bool
  {
    if !flag { MacBridge.shared.showMainWindow() }
    return true
  }

  // Handoff from the iPhone (PRD_v18 section 7).
  override func application(
    _ application: NSApplication, willContinueUserActivityWithType type: String
  ) -> Bool {
    type == MacBridge.readingActivity
  }

  override func application(
    _ application: NSApplication, continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([NSUserActivityRestoring]) -> Void
  ) -> Bool {
    MacBridge.shared.continueActivity(userActivity)
  }
}
