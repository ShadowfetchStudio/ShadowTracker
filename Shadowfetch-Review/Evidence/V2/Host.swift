import AppKit
import SwiftUI

@testable import ShadowTrackerCore

// In-process AX only. Some SwiftUI elements implement these selectors without
// formal NSAccessibilityProtocol conformance, so use optional ObjC dispatch.
@MainActor struct Node {
  let object: AnyObject
  var enabled: Bool? { object.isAccessibilityEnabled?() }
  var role: String { object.accessibilityRole?()?.rawValue ?? "" }
  var label: String { object.accessibilityLabel?() ?? "" }
  var help: String { object.accessibilityHelp?() ?? "" }
  var placeholder: String { object.accessibilityPlaceholderValue?() ?? "" }
  var value: String {
    let read: (() -> Any?)? = object.accessibilityValue
    let value = read?()
    return value.map { String(describing: $0) } ?? object.accessibilityValueDescription?() ?? ""
  }
  var summary: String {
    [role, label, value, help, placeholder].filter { !$0.isEmpty }.joined(separator: " | ")
  }
  var tree: [Node] {
    [self] + (object.accessibilityChildren?() ?? []).flatMap { Node(object: $0 as AnyObject).tree }
  }
}

@MainActor final class Host {
  let host: NSView
  let window: NSWindow
  init<V: View>(_ view: V, dark: Bool = false) {
    host = NSHostingView(rootView: view.environment(\.colorScheme, dark ? .dark : .light))
    let rect = NSRect(origin: .zero, size: host.fittingSize)
    window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    window.appearance = host.appearance
    window.contentView = host
    host.frame = rect
    settle()
  }
  func settle() {
    RunLoop.main.run(until: Date().addingTimeInterval(0.15))
    host.layoutSubtreeIfNeeded()
    window.displayIfNeeded()
    if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
      host.cacheDisplay(in: host.bounds, to: bitmap)
    }
    precondition(!window.isVisible)
  }
  var nodes: [Node] { Node(object: host).tree }
  var text: String { nodes.map(\.summary).joined(separator: "\n") }
}
