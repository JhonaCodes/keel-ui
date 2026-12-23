import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    let resources = Bundle.main.resourceURL
    let bundled = resources?.appendingPathComponent("native/macos_arm64")
    let workspace = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
      .appendingPathComponent("../keel-core/native/macos_arm64")
    if let bundled, FileManager.default.fileExists(atPath: bundled.path) {
      setenv("LITERTLM_LIB_DIR", bundled.path, 0)
    } else if FileManager.default.fileExists(atPath: workspace.path) {
      setenv("LITERTLM_LIB_DIR", workspace.standardizedFileURL.path, 0)
    }
    super.applicationDidFinishLaunching(notification)
  }

  /// Closing the window only hides it (`MainFlutterWindow.close`): what is
  /// running goes on. Cmd+Q is what quits.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  /// The Dock icon brings the hidden window back as it was. Also with another
  /// window of Keel still open, which is why `flag` is not what decides.
  override func applicationShouldHandleReopen(
    _ sender: NSApplication, hasVisibleWindows flag: Bool
  ) -> Bool {
    guard let window = mainFlutterWindow, !window.isVisible, !window.isMiniaturized else {
      return true
    }
    window.makeKeyAndOrderFront(nil)
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
