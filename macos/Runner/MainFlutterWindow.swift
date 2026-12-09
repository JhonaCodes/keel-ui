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

    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { controller in
      RegisterGeneratedPlugins(registry: controller)
    }

    super.awakeFromNib()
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
