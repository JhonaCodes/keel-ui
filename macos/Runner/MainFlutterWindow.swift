import Cocoa
import FlutterMacOS
import desktop_multi_window

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    FirstClick.enable()

    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    Self.registerChatSender(flutterViewController)

    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { controller in
      RegisterGeneratedPlugins(registry: controller)
      Self.registerChatSender(controller)
    }

    super.awakeFromNib()
  }

  /// The red button and Cmd+W hide the window instead of closing it: the app
  /// goes on with everything as it is, and the Dock icon shows it again.
  override func close() {
    guard styleMask.contains(.fullScreen) else {
      orderOut(nil)
      return
    }
    // Hidden in full screen it would leave its empty black space behind.
    var exited: NSObjectProtocol?
    exited = NotificationCenter.default.addObserver(
      forName: NSWindow.didExitFullScreenNotification, object: self, queue: .main
    ) { [weak self] _ in
      if let exited { NotificationCenter.default.removeObserver(exited) }
      self?.orderOut(nil)
    }
    toggleFullScreen(nil)
  }

  private static func registerChatSender(_ controller: FlutterViewController) {
    let channel = FlutterMethodChannel(name: "keel/chatgpt-draft", binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      if call.method == "checkPermission" {
        do { try ChatGPTDraftSender.checkPermission(); result(nil) }
        catch { result(FlutterError(code: "accessibility", message: nil, details: nil)) }
        return
      }
      guard call.method == "submitDraft", let draft = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          try ChatGPTDraftSender.submit(draft)
          DispatchQueue.main.async { result(nil) }
        } catch {
          let code = (error as? ChatGPTDraftSender.Failure)?.rawValue ?? "uncertain"
          DispatchQueue.main.async { result(FlutterError(code: code, message: nil, details: nil)) }
        }
      }
    }
  }
}

/// El primer clic sobre una ventana inactiva de Keel llega al botón.
///
/// macOS le pregunta a la vista si acepta el clic que activa la ventana
/// (`acceptsFirstMouse`); la de Flutter dice que no, así que ese clic solo
/// enfocaba la ventana y había que hacer un segundo. Se cambia en la CLASE
/// `FlutterView`, una sola vez: vale para la ventana principal y para todas
/// las que abre `desktop_multi_window` (Keel AI aparte, entre otras).
private enum FirstClick {
  static func enable() {
    guard
      let viewClass = NSClassFromString("FlutterView"),
      let base = class_getInstanceMethod(
        NSView.self, #selector(NSView.acceptsFirstMouse(for:)))
    else { return }
    let accepts: @convention(block) (AnyObject, NSEvent?) -> Bool = { _, _ in true }
    class_replaceMethod(
      viewClass,
      #selector(NSView.acceptsFirstMouse(for:)),
      imp_implementationWithBlock(accepts),
      method_getTypeEncoding(base))
  }
}
