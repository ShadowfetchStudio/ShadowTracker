import AppKit
import SwiftUI
@testable import ShadowTrackerCore

// In-process AX only. Some SwiftUI elements implement these selectors without
// formal NSAccessibilityProtocol conformance, so use optional ObjC dispatch.
@MainActor struct Node {
    let object: AnyObject
    var role: String { object.accessibilityRole?()?.rawValue ?? "" }
    var label: String { object.accessibilityLabel?() ?? "" }
    var enabled: Bool { object.isAccessibilityEnabled?() ?? false }
    var help: String { object.accessibilityHelp?() ?? "" }
    var value: String {
        let read: (() -> Any?)? = object.accessibilityValue
        let value = read?()
        if let value = value as? String { return value }
        if let value = value as? NSNumber { return value.stringValue }
        return object.accessibilityValueDescription?() ?? ""
    }
    var summary: String { [role, label, value, help].filter { !$0.isEmpty }.joined(separator: " | ") }
    var tree: [Node] {
        [self] + (object.accessibilityChildren?() ?? []).flatMap { Node(object: $0 as AnyObject).tree }
    }
}

private final class Scanner: @unchecked Sendable {
    private let lock = NSLock()
    private var calls = 0
    let gate = DispatchSemaphore(value: 0)
    var count: Int { lock.withLock { calls } }
    func scan() throws -> AccountDiscovery.ScanReport {
        let n = lock.withLock { calls += 1; return calls }
        let a = AccountProfile(provider: .codex, label: "Blue")
        let b = AccountProfile(provider: .muse, label: "Gold")
        switch n {
        case 1: return .init(profiles: [a,b], issue: .cockpitAccess)
        case 2:
            precondition(gate.wait(timeout: .now() + 5) == .success)
            return .init(profiles: [b,a], issue: nil)
        case 3: return .init(profiles: [b], issue: nil)
        case 4: return .init(profiles: [], issue: .cockpitFormat)
        case 5: return .init(profiles: [], issue: nil)
        case 6: throw CocoaError(.fileReadNoPermission)
        case 7: return .init(profiles: [b,a], issue: nil)
        default: fatalError("Unexpected scan")
        }
    }
}

@main @MainActor struct Discovery {
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        let folder = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("synthetic")
        let store = ProfileStore(baseDirectory: folder)
        let engine = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: folder),
                                        probes: [:], deleteToken: { _ in fatalError("Unexpected credential operation") })
        let scanner = Scanner()
        var imports = 0
        let view = LocalAccountsView(engine: engine, onImported: { imports += 1 }, onManual: {}, onCancel: {},
                                     discover: { try scanner.scan() })
        let host = NSHostingView(rootView: view)
        let rect = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = host
        host.frame = rect
        func settle() {
            RunLoop.main.run(until: Date().addingTimeInterval(0.20))
            host.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: bitmap)
            }
            precondition(!window.isVisible)
        }
        func table(_ v: NSView) -> NSTableView? {
            if let t = v as? NSTableView { return t }
            for child in v.subviews { if let result = table(child) { return result } }
            return nil
        }
        func rows() -> [Node] {
            guard let t = table(host) else { return [] }
            return (0..<t.numberOfRows).flatMap { i -> [Node] in
                guard let row = t.rowView(atRow: i, makeIfNecessary: true) else { return [] }
                return Array(Node(object: row).tree.dropFirst())
            }
        }
        func nodes() -> [Node] { Node(object: host).tree + rows() }
        func item(_ label: String) -> Node? { nodes().first { $0.label == label } }
        func contains(_ text: String) -> Bool { nodes().contains { $0.summary.contains(text) } }
        func dump(_ title: String) {
            print("\n[\(scanner.count) · \(title)]")
            for n in nodes() where !n.summary.isEmpty {
                if n.role == "AXButton" || n.role == "AXCheckBox" {
                    print(n.summary, n.enabled ? "enabled" : "disabled")
                } else if n.role == "AXStaticText" && !n.value.hasPrefix("ShadowTracker looks") {
                    print(n.summary)
                }
            }
        }
        var checks = 0, failed = 0
        func check(_ ok: Bool, _ title: String) {
            checks += 1
            if !ok { failed += 1 }
            print(ok ? "PASS" : "FAIL", title)
        }
        func press(_ label: String) {
            guard let n = item(label), n.enabled else {
                check(false, "Missing or disabled action \(label)")
                return
            }
            let result = n.object.accessibilityPerformPress?() ?? false
            print(result ? "AXPress" : "WARN AXPress returned false for", label)
            settle()
        }
        func retryShortcut() {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: "r", charactersIgnoringModifiers: "r", isARepeat: false, keyCode: 15)!
            _ = window.performKeyEquivalent(with: event)
            settle()
        }
        let blue = "Blue, Auto-detected", gold = "Gold, Auto-detected"
        print(ProcessInfo.processInfo.operatingSystemVersionString)
        settle()
        settle()
        dump("partial with usable accounts")
        check(scanner.count == 1 && contains("Scan incomplete.") && contains("Check read access") &&
              contains("then choose Scan Again."), "partial result provides explicit recovery instructions")
        check(item(blue)?.value == "0" && item(gold)?.value == "0" && item("Add Selected")?.enabled == false,
              "initial choices empty and Add Selected disabled")
        press(blue)
        check(item("Add Selected (1)")?.enabled == true && item(blue)?.value == "1", "first selection enables Add Selected (1)")
        press(gold)
        check(item("Add Selected (2)")?.enabled == true, "second selection raises count to two")
        press(gold)
        check(item("Add Selected (1)")?.enabled == true && item(gold)?.value == "0", "deselecting lowers count")
        retryShortcut()
        check(scanner.count == 2 && imports == 0, "Cmd-R retries the partial scan exactly once")
        retryShortcut()
        check(scanner.count == 2 && imports == 0, "Cmd-R cannot repeat a held scan")
        dump("held rescan")
        check(scanner.count == 2 && item("Scan Again")?.enabled == false && item("Add Selected")?.enabled == false,
              "rescan disables repeat scan and import while held")
        scanner.gate.signal()
        settle()
        dump("complete, reordered, new IDs")
        check(scanner.count == 2 && !contains("Scan incomplete") && item("Scan Again")?.enabled == true,
              "successful retry clears warning and enables Scan Again")
        check(item(blue)?.value == "1" && item(gold)?.value == "0" && item("Add Selected (1)")?.enabled == true,
              "previous choice follows its source across reordered IDs")
        press("Scan Again")
        dump("selected source removed")
        check(scanner.count == 3 && item(blue) == nil && item(gold)?.value == "0" && item("Add Selected")?.enabled == false,
              "a removed choice cannot import a different candidate")
        press("Scan Again")
        dump("partial without usable accounts")
        check(scanner.count == 4 && contains("Some profiles couldn’t be checked") && contains("Update credentials.json") &&
              item("Scan Again")?.enabled == true && item("Add Account…")?.enabled == true,
              "partial empty result offers corrective action, retry and manual entry")
        press("Scan Again")
        dump("complete empty scan")
        check(scanner.count == 5 && contains("No local profiles found") && !contains("Scan incomplete"),
              "a successful empty scan is distinguished from partial discovery")
        press("Scan Again")
        dump("simulated folder denial")
        check(scanner.count == 6 && contains("Check folder access") && item("Scan Again")?.enabled == true,
              "folder failure offers recovery and retry")
        retryShortcut()
        check(scanner.count == 7 && item(blue)?.value == "0" && !contains("Check folder access"),
              "next successful scan resets error and selections")
        check(engine.profiles.isEmpty && store.loadProfiles().isEmpty && imports == 0, "scans and selection never enroll profiles")
        press(blue)
        press("Add Selected (1)")
        check(imports == 1 && engine.profiles.map(\.label) == ["Blue"] && store.loadProfiles() == engine.profiles,
              "explicit import persists only the chosen synthetic profile")
        precondition(!NSApp.windows.contains(where: \.isVisible))
        print("Checks", checks, "failures", failed)
        if failed > 0 { exit(1) }
    }
}
