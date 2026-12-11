import Cocoa
import ApplicationServices

/// Uses the browser's accessibility tree. The only action is AXPress on
/// the send button next to the exact draft Keel put on chatgpt.com.
enum ChatGPTDraftSender {
  enum Failure: String, Error {
    case accessibility, browser, draft, uncertain
  }

  static func browser() throws -> URL {
    guard let app = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://chatgpt.com/")!) else {
      throw Failure.browser
    }
    return app
  }

  static func checkPermission() throws {
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
    guard AXIsProcessTrustedWithOptions(options as CFDictionary) else { throw Failure.accessibility }
  }

  private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
  }

  private static func element(_ node: AXUIElement, _ name: String) -> AXUIElement? {
    guard let value = attribute(node, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
  }

  private static func role(_ node: AXUIElement) -> String {
    attribute(node, kAXRoleAttribute) as? String ?? ""
  }

  private static func isChatDocument(_ node: AXUIElement) -> Bool {
    guard role(node) == "AXWebArea", let url = attribute(node, kAXURLAttribute) as? URL else { return false }
    return url.scheme == "https" && url.host == "chatgpt.com" && (url.port == nil || url.port == 443)
  }

  private static func find(in root: AXUIElement, limit: Int, matching: (AXUIElement) -> Bool) -> AXUIElement? {
    var stack = [root]
    for _ in 0..<limit {
      guard let node = stack.popLast() else { break }
      if matching(node) { return node }
      // Never search an embedded frame or a different page.
      if role(node) == "AXWebArea" && !CFEqual(root, node) { continue }
      if let children = attribute(node, kAXChildrenAttribute) as? [AXUIElement] {
        stack.append(contentsOf: children.reversed())
      }
    }
    return nil
  }

  private static func sendButton(for draft: AXUIElement) -> AXUIElement? {
    var group = draft
    let labels = ["send", "send message", "send prompt", "enviar", "enviar mensaje"]
    for _ in 0..<5 {
      guard let parent = element(group, kAXParentAttribute), role(parent) != "AXWebArea" else { break }
      group = parent
      if let button = find(in: group, limit: 65, matching: { node in
        guard role(node) == kAXButtonRole, attribute(node, kAXEnabledAttribute) as? Bool == true else { return false }
        return [kAXTitleAttribute, kAXDescriptionAttribute].contains { key in
          guard let label = attribute(node, key) as? String else { return false }
          return labels.contains(label.lowercased())
        }
      }) { return button }
    }
    return nil
  }

  static func submit(_ prompt: String) throws {
    guard !prompt.isEmpty, AXIsProcessTrusted() else { throw Failure.accessibility }
    let browserURL = try browser()
    guard let bundleID = Bundle(url: browserURL)?.bundleIdentifier else { throw Failure.browser }
    let deadline = ProcessInfo.processInfo.systemUptime + 25
    repeat {
      for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID) {
        let browser = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(browser, 0.5)
        guard let window = element(browser, kAXFocusedWindowAttribute),
              let doc = find(in: window, limit: 500, matching: isChatDocument),
              let draft = find(in: doc, limit: 1200, matching: { node in
                [kAXTextAreaRole, kAXTextFieldRole].contains(role(node)) &&
                  attribute(node, kAXValueAttribute) as? String == prompt
              }), let button = sendButton(for: draft),
              isChatDocument(doc), attribute(draft, kAXValueAttribute) as? String == prompt
        else { continue }
        guard AXUIElementPerformAction(button, kAXPressAction as CFString) == .success else {
          throw Failure.uncertain
        }
        return
      }
      Thread.sleep(forTimeInterval: 0.35)
    } while ProcessInfo.processInfo.systemUptime < deadline
    throw Failure.draft
  }
}
