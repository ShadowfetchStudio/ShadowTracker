import AppKit
import SwiftUI
@testable import ShadowTrackerCore

// In-process AX only. Some SwiftUI elements implement these selectors without
// formal NSAccessibilityProtocol conformance, so use optional ObjC dispatch.
@MainActor struct Node {
    let object: AnyObject
    var role: String { object.accessibilityRole?()?.rawValue ?? "" }
    var label: String { object.accessibilityLabel?() ?? "" }
    var help: String { object.accessibilityHelp?() ?? "" }
    var placeholder: String { object.accessibilityPlaceholderValue?() ?? "" }
    var value: String {
        let read: (() -> Any?)? = object.accessibilityValue
        let value = read?()
        return value.map { String(describing: $0) } ?? object.accessibilityValueDescription?() ?? ""
    }
    var summary: String { [role, label, value, help, placeholder].filter { !$0.isEmpty }.joined(separator: " | ") }
    var tree: [Node] {
        [self] + (object.accessibilityChildren?() ?? []).flatMap { Node(object: $0 as AnyObject).tree }
    }
}

@main @MainActor struct DashboardAX {
    static var checks = 0, failed = 0
    static func check(_ condition: Bool, _ description: String) {
        checks += 1
        if !condition { failed += 1 }
        print(condition ? "PASS" : "FAIL", description)
    }

    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        // Enable AX tree creation only in this process. AppKit has no typed
        // setter for this attribute. No system preferences or AX clients.
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        for scenario in ["welcome", "paused", "compare", "expired", "unpaired", "repair"] {
            try exercise(scenario)
        }
        print("Checks", checks, "failures", failed)
        if failed != 0 { exit(1) }
    }

    static func exercise(_ scenario: String) throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(scenario)
        let profiles = ProfileStore(baseDirectory: root)
        let history = UsageHistoryStore(baseDirectory: root)
        let count = scenario == "welcome" ? 0 : scenario == "compare" ? 2 : 1
        let accounts = Array([
            AccountProfile(provider: .codex, label: "Alpine", accountIdentifier: "t@alpine.invalid", isEnabled: scenario != "paused"),
            AccountProfile(provider: .claude, label: "Bay", accountIdentifier: "l@bay.invalid", sortOrder: 1)
        ].prefix(count))
        try profiles.saveProfiles(accounts)
        let snapshots = accounts.map { p in
            var snapshot = UsageSnapshot(accountID: p.id, provider: p.provider, planName: "TestPlan", windows: [
                QuotaWindow(id: "s", title: "5-Hour Session", usedPercent: p.provider == .codex ? 38 : 91,
                            windowDurationSeconds: 18000, resetsAt: Date().addingTimeInterval(scenario == "expired" ? -60 : 7200)),
                QuotaWindow(id: "w", title: "Weekly", usedPercent: 12,
                            windowDurationSeconds: 604800, resetsAt: Date().addingTimeInterval(259200))
            ])
            if scenario == "repair" {
                snapshot.windows = []
                snapshot.state = .authRequired(message: "Choose Edit Connection.")
            }
            snapshot.sourceFingerprint = p.authSource.readingFingerprint
            return snapshot
        }
        precondition(history.saveCachedSnapshots(Dictionary(uniqueKeysWithValues: zip(accounts.map(\.id), snapshots))))
        if let first = accounts.first {
            // The writer samples at fetchedAt. Test a separately dated
            // peak-only history as a distinct, interrupted write.
            let capture = snapshots[0].fetchedAt
            let latest = scenario == "unpaired" ? capture.addingTimeInterval(0.125) : capture
            var series = [
                UsageSample(timestamp: Date().addingTimeInterval(-3600), primaryUsedPercent: 18, paceZone: .healthy),
                UsageSample(timestamp: latest, primaryUsedPercent: 38, paceZone: .healthy)
            ]
            series[series.count - 1].seriesSource = first.authSource.readingFingerprint
            series[series.count - 1].seriesIdentity = first.readingIdentity
            precondition(history.saveHistory([first.id: series]))
        }
        let engine = UsageMonitorEngine(profileStore: profiles, historyStore: history, probes: [:],
                                        deleteToken: { _ in fatalError("Unexpected credential operation") })
        precondition(engine.persistenceError == nil)
        var events: [String] = []
        let view = PopoverDashboardView(
            engine: engine, onOpenSettings: { events.append("settings") }, onAddAccount: { events.append("add") },
            onEditAccount: { events.append("edit " + $0.label) }, onSignInAccount: { events.append("login " + $0.label) },
            onQuit: { events.append("quit") }, onFindAccounts: { events.append("find") }, onManageAccounts: { events.append("manage") }
        ).dynamicTypeSize(.accessibility2)
        let host = NSHostingView(rootView: view)
        let rect = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = host
        host.frame = rect

        func settle() {
            RunLoop.main.run(until: Date().addingTimeInterval(0.21))
            host.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: bitmap)
            }
            precondition(!window.isVisible)
        }
        func nodes() -> [Node] { Node(object: host).tree }
        func dump(_ name: String) {
            print("\n[\(name)]", host.bounds.size)
            for item in nodes() { print(item.summary) }
        }
        func item(_ label: String) -> Node? { nodes().first { $0.label == label } }
        func press(_ label: String, callback: String? = nil) {
            let before = events
            let ok = item(label)?.object.accessibilityPerformPress?() ?? false
            settle()
            check(ok && events == before + (callback.map { [$0] } ?? []), "AXPress " + label)
        }
        func command(_ key: String, _ code: UInt16, callback: String) {
            let before = events
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: code)!
            check(window.performKeyEquivalent(with: event) && events == before + [callback], "window Cmd-" + key + " → " + callback)
        }
        func findShortcut(available: Bool) {
            let before = events
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command, .option],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: "l", charactersIgnoringModifiers: "l", isARepeat: false, keyCode: 37)!
            let handled = window.performKeyEquivalent(with: event)
            settle()
            check(handled == available && events == before + (available ? ["find"] : []),
                  "Option-Cmd-L availability \(available) and discovery callback")
        }
        func search(_ query: String) {
            let input = nodes().first { $0.role == "AXTextField" && $0.placeholder == "Find an account" }?.object
            guard let field = (input as? NSCell)?.controlView as? NSTextField ?? input as? NSTextField,
                  window.makeFirstResponder(field), let editor = field.currentEditor() as? NSTextView else {
                check(false, "search field editor")
                return
            }
            editor.insertText(query, replacementRange: NSRange(location: 0, length: editor.string.utf16.count))
            settle()
        }
        settle()
        dump(scenario)
        check(item("ShadowTracker")?.role == "AXHeading", "heading")
        switch scenario {
        case "welcome":
            press("Add Account…", callback: "add")
            press("Find Local Accounts…", callback: "find")
            findShortcut(available: true)
            command("n", 45, callback: "add")
            command(",", 43, callback: "settings")
            command("q", 12, callback: "quit")
            press("Explore with Sample Data")
            check(engine.isDemoMode && engine.displayedProfiles.count == 6, "sample mode")
            findShortcut(available: false)
            press("Exit Preview")
            check(!engine.isDemoMode && item("Add Account…") != nil, "return to welcome")
        case "paused":
            check(nodes().contains { $0.value == "Tracking is paused" } && item("Refresh all accounts") == nil, "paused state")
            press("Manage Accounts…", callback: "manage")
        case "repair":
            press("Edit Connection for Alpine", callback: "edit Alpine")
        case "unpaired":
            check(nodes().contains { $0.value.contains("Usage readings disagree") }, "unpaired timestamps warn")
            check(item("Retry Alpine") != nil, "unpaired timestamps offer retry")
            check(item("Weekly") == nil && item("5-Hour Session") == nil && engine.menuBarSummary.label == nil,
                  "unpaired readings cannot claim a current quota")
        case "compare":
            findShortcut(available: true)
            check(item("Filter by provider")?.role == "AXPopUpButton" && item("Filter by provider")?.value == "All providers", "provider picker")
            check(item("Refresh all accounts")?.role == "AXButton", "refresh label")
            check(item("Tightest quota, Bay · 5-Hour Session, 9% left") != nil, "tightest quota")
            let bars = nodes().filter { ["5-Hour Session", "Weekly"].contains($0.label) }
            check(bars.count == 4 && bars.allSatisfy { $0.role == "AXStaticText" && $0.value.contains("Resets in") && $0.value.contains("Even pace") }, "four readable quotas")
            check(bars.contains { $0.value.contains("9% left, Nearly empty") }, "critical quota warning")
            command("n", 45, callback: "add")
            let first = "Alpine, Codex · TestPlan · t@alpine.invalid"
            press(first)
            dump("expanded")
            check(item(first)?.value == "Expanded" && item("Refresh Alpine") != nil, "expanded account actions")
            check(item("Highest usage trend")?.role == "AXStaticText" && item("Highest usage trend")?.value.contains("38%") == true, "usage trend")
            press("Edit Alpine", callback: "edit Alpine")
            press(first)
            check(item(first)?.value == "Collapsed", "collapse")
            press("Pin Alpine to the menu bar")
            check(engine.menuBarProfile?.id == accounts.first?.id && nodes().contains { $0.label.hasPrefix("Pinned account, Alpine") }, "pin changes headline")
            press("Unpin Alpine")
            search("Bay")
            dump("filtered")
            check(item(first) == nil && item("Pin Bay to the menu bar") != nil, "one match")
            press("Clear search")
            search("absent")
            check(nodes().contains { $0.value == "No matching accounts" }, "empty search")
            press("Clear Filters")
            check(item(first) != nil && item("Pin Bay to the menu bar") != nil, "recover both accounts")
            press("Hide account details")
            dump("private")
            let text = nodes().map(\.summary).joined()
            check(engine.settings.privateDashboard && !["Alpine", "Bay", ".invalid", "TestPlan"].contains(where: text.contains), "AX identity redaction")
            press("Show account details")
            engine.settings.percentageMode = .used
            settle()
            check(item("5-Hour Session")?.value.contains("38% used") == true, "used mode")
        default:
            check(item("5-Hour Session")?.value.contains("Last reading, 62% left, Awaiting update") == true && item("Retry Alpine") != nil, "expired reading and retry")
        }
    }
}
