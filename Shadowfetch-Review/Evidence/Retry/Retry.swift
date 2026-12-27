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
    var summary: String { [role, label, value, help, placeholder].filter { !$0.isEmpty }.joined(separator: " | ") }
    var tree: [Node] {
        [self] + (object.accessibilityChildren?() ?? []).flatMap { Node(object: $0 as AnyObject).tree }
    }
}

@MainActor private final class Counter { var calls = 0 }

private struct Card: View {
    let row: DashboardAccount
    let settings: AppSettings
    let now: Date
    let counter: Counter
    @State private var expanded = false

    var body: some View {
        AccountCardView(row: row, samples: [], settings: settings, now: now, demo: false,
                        isExpanded: expanded, onToggleExpand: { expanded.toggle() },
                        onRefresh: { counter.calls += 1 }, onSignIn: { fatalError("No sign-in") },
                        onTogglePin: { fatalError("No pin") }, onEdit: { fatalError("No edit") })
            .frame(width: 374, height: 440, alignment: .top)
    }
}
@MainActor private final class Host {
    let host: NSView
    let window: NSWindow
    init<V: View>(_ view: V) {
        host = NSHostingView(rootView: view)
        let rect = NSRect(origin: .zero, size: host.fittingSize)
        window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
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
    func press(_ node: Node) -> Bool {
        let ok = node.object.accessibilityPerformPress?() ?? false
        settle()
        return ok
    }
}

@main @MainActor struct Retry {
    static var checks = 0, failures = 0
    static func check(_ condition: Bool, _ description: String) {
        checks += 1
        if !condition { failures += 1 }
        print(condition ? "PASS" : "FAIL", description)
    }

    static func run(hidden: Bool) {
        let now = Date()
        let deadline = Date(timeIntervalSince1970: ceil(now.timeIntervalSince1970 + 3))
        let time = deadline.formatted(date: .abbreviated, time: .standard)
        let profile = AccountProfile(provider: .codex, label: "Fixture-label", accountIdentifier: "fixture@demo.invalid",
                                     authSource: .customDirectory(path: "Fixture-directory"))
        var snapshot = UsageRequest.rateLimited(profile: profile, source: "Fixture-source", until: deadline)
        if case .error(let diagnostic) = snapshot.state {
            snapshot.state = .error(message: diagnostic + " Fixture-diagnostic")
        }
        snapshot.planName = "Fixture-plan"
        snapshot.accountEmail = "fixture@demo.invalid"
        snapshot.credits = CreditsInfo(note: "Fixture-note")
        if hidden {
            snapshot.windows = [QuotaWindow(id: "quota", title: "Daily", usedPercent: 38)]
            snapshot.fetchedAt = now.addingTimeInterval(-600)
        }
        var settings = AppSettings()
        settings.privateDashboard = hidden
        let row = DashboardAccount.rows(profiles: [profile], snapshots: [profile.id: snapshot], privateMode: hidden,
                                        filter: nil, search: "", grouping: .customOrder, now: now)[0]
        let counter = Counter()
        let host = Host(Card(row: row, settings: settings, now: now, counter: counter))
        defer { host.window.close() }
        func button(_ title: String) -> Node? {
            host.nodes.first { $0.role == "AXButton" && $0.label == title + " " + row.title }
        }
        func inspect(_ stage: String) {
            print("[\(stage)]")
            for node in host.nodes where !node.label.isEmpty || !node.value.isEmpty {
                if node.role == "AXButton" { print(node.summary, "enabled=\(String(describing: node.enabled))") }
                else { print(node.summary) }
            }
            if stage != "collapsed" {
                let date = snapshot.fetchedAt.formatted(date: .abbreviated, time: .shortened)
                check(hidden ? host.text.contains("Reading from \(date)") : !host.text.contains("Reading from"),
                      "reading time appears only with retained usage · \(stage)")
            }
            if hidden {
                check(!host.text.localizedCaseInsensitiveContains("fixture") && host.text.contains("Account details hidden"),
                      "private AX tree hides synthetic label, address, plan, source, note and diagnostic")
            } else {
                check(host.text.contains("Fixture-label") && host.text.contains("fixture@demo.invalid"),
                      "public control exposes fixture identity")
            }
        }
        print("\n[\(hidden ? "Private with last reading" : "Public without reading") · deadline \(time)]")
        inspect("collapsed")
        check(button("Retry")?.enabled == false && button("Refresh") == nil, "only Retry present and disabled before expansion")
        check(host.text.contains("Try again after \(time)"), "collapsed card gives the exact wait time")
        let toggle = host.nodes.first { $0.role == "AXButton" && $0.value == "Collapsed" }
        check(toggle.map(host.press) == true && host.text.contains("Expanded"), "AXPress expands the card")
        inspect("expanded, waiting")
        check(host.text.contains("Try again after \(time)"), "expanded card gives the exact wait time")
        if hidden { check(host.text.contains("Last reading"), "retains prior reading context") }
        for name in ["Retry", "Refresh"] {
            let control = button(name)
            check(control?.enabled == false, "\(name) disabled before deadline")
            let before = counter.calls
            let result = control.map(host.press)
            print("AXPress", name, String(describing: result), "callbacks", counter.calls - before)
            check(control != nil && counter.calls == before, "\(name) cannot trigger early")
        }
        check(Date() < deadline, "waiting checks completed before deadline")
        RunLoop.main.run(until: deadline.addingTimeInterval(-0.3))
        check(Date() < deadline && button("Retry")?.enabled == false && button("Refresh")?.enabled == false,
              "both controls still disabled near deadline")
        // No root view replacement, state update, or advance of the input dashboard clock.
        RunLoop.main.run(until: deadline.addingTimeInterval(0.45))
        host.settle()
        inspect("expired with fixed dashboard clock")
        check(host.text.contains("You can retry now.") && !host.text.contains("Try again after"),
              "timeline replaces the wait message by 0.6 s after deadline")
        for name in ["Retry", "Refresh"] {
            let control = button(name)
            check(control?.enabled == true, "\(name) enabled after deadline")
            let before = counter.calls
            let result = control.map(host.press)
            print("AXPress", name, String(describing: result), "callbacks", counter.calls - before)
            check(result == true && counter.calls == before + 1, "\(name) triggers exactly once after deadline")
        }
    }

    // Compare the same collapsed Codex balance before, at and after staleness.
    static func creditAges() {
        let now = Date()
        let deadline = now.addingTimeInterval(5)
        let time = deadline.formatted(date: .abbreviated, time: .standard)
        let amount = 7.50.formatted(.currency(code: "USD"))
        var panels: [(Host, String, String?)] = []
        defer { for (panel, _, _) in panels { panel.window.close() } }
        for hidden in [false, true] {
            var settings = AppSettings()
            settings.privateDashboard = hidden
            for (seconds, age) in [(600, nil), (2099, nil), (2100, nil), (2101, "35m ago"), (3600, "1h ago")] {
                let profile = AccountProfile(provider: .codex, label: "Fixture-credit")
                var snapshot = UsageSnapshot(accountID: profile.id, provider: .codex,
                                             credits: CreditsInfo(remainingUSD: 7.50, note: "Fixture-note"),
                                             fetchedAt: now.addingTimeInterval(-Double(seconds)))
                snapshot.retryAfter = deadline
                let row = DashboardAccount.rows(profiles: [profile], snapshots: [profile.id: snapshot], privateMode: hidden,
                                                filter: nil, search: "", grouping: .customOrder, now: now)[0]
                let host = Host(Card(row: row, settings: settings, now: now, counter: Counter()))
                let label = "\(hidden ? "private" : "public") balance, \(seconds)s old"
                let expected = age.map { "Last reading · \($0)" }
                panels.append((host, label, expected))
                let text = host.text
                print("[\(label)]", text)
                check(Date() < deadline && text.contains(amount) && text.contains("Try again after \(time)") &&
                      (!hidden || !text.contains("Fixture")), "\(label) keeps amount, deadline and privacy")
                check(expected.map(text.contains) ?? !text.contains("Last reading"), "\(label) indicates age when stale")
            }
        }
        RunLoop.main.run(until: deadline.addingTimeInterval(0.45))
        for (host, label, expected) in panels {
            host.settle()
            let text = host.text
            check(text.contains(amount) && !text.contains("Try again after") &&
                  (expected.map(text.contains) ?? !text.contains("Last reading")),
                  "\(label) preserves the same age context after expiry")
        }
    }

    static func main() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        run(hidden: false)
        run(hidden: true)
        creditAges()
        precondition(!NSApp.windows.contains(where: \.isVisible))
        print("Summary", checks - failures, "of", checks, "passed,", failures, "failed")
        if failures > 0 { exit(1) }
    }
}
