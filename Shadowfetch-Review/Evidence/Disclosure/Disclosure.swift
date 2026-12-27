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

/// The host only supplies expansion state and callbacks to the production card.
private struct Card: View {
    let row: DashboardAccount
    let model: UsageMonitorEngine
    @State private var expanded = false

    var body: some View {
        AccountCardView(row: row, samples: model.history[row.id] ?? [], settings: model.settings,
                        now: Date(), demo: model.isDemoMode, isExpanded: expanded,
                        onToggleExpand: { expanded.toggle() }, onRefresh: { fatalError("Unexpected refresh") },
                        onSignIn: { fatalError("Unexpected login") }, onTogglePin: { model.togglePin(for: row.id) },
                        onEdit: { fatalError("Unexpected editor") })
            .frame(width: 374)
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
        RunLoop.main.run(until: Date().addingTimeInterval(0.22))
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

@main @MainActor struct Disclosure {
    static var checks = 0, failures = 0
    static func check(_ condition: Bool, _ description: String) {
        checks += 1
        if !condition { failures += 1 }
        print(condition ? "PASS" : "FAIL", description)
    }
    static func engine(_ profiles: [AccountProfile] = [], minutes: [Int] = []) throws -> UsageMonitorEngine {
        let root = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(UUID().uuidString)
        let store = ProfileStore(baseDirectory: root)
        let history = UsageHistoryStore(baseDirectory: root)
        try store.saveProfiles(profiles)
        let readings = profiles.map { p in
            var snapshot = UsageSnapshot(accountID: p.id, provider: p.provider, windows: [
                QuotaWindow(id: "quota", title: "Daily", usedPercent: 38, windowDurationSeconds: 86400)
            ])
            snapshot.sourceFingerprint = p.authSource.readingFingerprint
            return snapshot
        }
        precondition(history.saveCachedSnapshots(Dictionary(uniqueKeysWithValues: readings.map { ($0.id,$0) })))
        if let profile = profiles.first, !minutes.isEmpty {
            let base = floor(Date().timeIntervalSince1970 / 1200) * 1200
            var samples = minutes.enumerated().map { index, minute in
                UsageSample(timestamp: Date(timeIntervalSince1970: base - Double(minute * 60)),
                            primaryUsedPercent: index == 0 ? 18 : 38, paceZone: .healthy)
            }
            samples[samples.count - 1].seriesSource = profile.authSource.readingFingerprint
            samples[samples.count - 1].seriesIdentity = profile.readingIdentity
            precondition(history.saveHistory([profile.id:samples]))
        }
        let model = UsageMonitorEngine(profileStore: store, historyStore: history, probes: [:],
                                       deleteToken: { _ in fatalError("Unexpected credential operation") })
        precondition(model.persistenceError == nil)
        return model
    }
    static func rows(_ model: UsageMonitorEngine) -> [DashboardAccount] {
        DashboardAccount.rows(profiles: model.displayedProfiles, snapshots: model.snapshots,
                              privateMode: model.settings.privateDashboard, filter: nil, search: "",
                              grouping: .customOrder, now: Date())
    }
    static func preview() throws {
        let model = try engine()
        model.settings.setPreview(true)
        model.settings.showSparklines = false
        for hidden in [true,false] {
            model.settings.privateDashboard = hidden
            let muse = rows(model).first { $0.profile.provider == .muse }!
            precondition(muse.snapshot?.credits?.note == "Contributor Mode: On")
            let host = Host(Card(row: muse, model: model))
            defer { host.window.close() }
            print("\n[Muse preview, private \(hidden), trends off]\n" + host.text)
            let control = host.nodes.first { $0.role == "AXButton" && $0.value == "Collapsed" }
            if let control {
                let pressed = host.press(control)
                print("AXPress", pressed)
                print(host.text)
            }
            if hidden {
                check(control == nil && !host.text.contains("Expanded"), "ST-53 private note-only card has no disclosure")
                check(!host.text.contains("Contributor Mode") && !host.text.contains("Power"), "no hidden note or account label")
            } else {
                check(control != nil && host.text.contains("Contributor Mode: On"), "public preview expands to its note")
            }
        }
    }
    static func trend(minutes: [Int], gaps: Int) throws {
        let a = AccountProfile(provider: .codex, label: "Trend fixture")
        let model = try engine([a], minutes: minutes)
        let segments = model.history[a.id]?.contiguousReadings.count ?? 0
        check(segments == gaps + 1, "expected graph breaks = \(gaps)")
        let panel = Host(PopoverDashboardView(engine: model, onOpenSettings: {}, onAddAccount: {},
                                             onEditAccount: { _ in }, onSignInAccount: { _ in }, onQuit: {}))
        defer { panel.window.close() }
        let button = panel.nodes.first { $0.role == "AXButton" && $0.value == "Collapsed" }
        check(button.map(panel.press) == true, "expand non-preview dashboard account")
        let text = panel.nodes.filter { $0.role == "AXStaticText" }
        let trend = text.first { $0.label == "Highest usage trend" }
        print("\n[expected gaps = \(gaps), minutes before anchor \(minutes)]")
        for node in text { print(node.summary) }
        let description = trend?.value.lowercased() ?? ""
        check(description.contains("18%") && description.contains("38%"), "trend retains first and latest values")
        let count = gaps == 1 ? "1 gap" : "\(gaps) gaps"
        if gaps == 0 {
            check(!description.contains("1 gap") && !description.contains("2 gaps"), "continuous readings do not claim a gap")
        } else {
            check(description.contains(count), "ST-43 AX trend value identifies \(count)")
            check(text.contains { $0.label != "Highest usage trend" && $0.summary.lowercased().contains(count) },
                  "ST-43 separate text summary identifies \(count)")
        }
    }
    static func pins() throws {
        let profiles = [AccountProfile(provider: .codex, label: "Work"),
                        AccountProfile(provider: .claude, label: "Work", sortOrder: 1),
                        AccountProfile(provider: .codex, label: "Codex · Work", sortOrder: 2)]
        let model = try engine(profiles)
        let labels = rows(model)
        print("\n[Generated-title collision]")
        var commands = [String]()
        for row in labels {
            let card = Host(Card(row: row, model: model))
            defer { card.window.close() }
            let pin = card.nodes.first { $0.role == "AXButton" && $0.label.hasPrefix("Pin ") }
            print(row.profile.provider.displayName, row.profile.label, "→", pin?.label ?? "no command")
            if let pin { commands.append(pin.label) }
            check(pin.map(card.press) == true && model.menuBarProfile?.id == row.id, "pin action selects row \(row.profile.sortOrder + 1)")
            let settings = Host(SettingsView(engine: model, onSignInAccount: { _ in }, onEdit: { _ in },
                                             onFind: {}, tab: .display))
            defer { settings.window.close() }
            let names = settings.nodes.filter { $0.role == "AXStaticText" }.map(\.value)
            let pinned = names.firstIndex(of: "Pinned account").flatMap { names.dropFirst($0 + 1).first }
            print("Pinned Settings value", pinned ?? "missing")
            check(pinned == row.title, "ST-44 Settings matches pinned row \(row.profile.sortOrder + 1) title")
        }
        check(commands.count == 3 && Set(commands).count == 3, "ST-44 all three Pin commands are distinct")
    }
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        print(ProcessInfo.processInfo.operatingSystemVersionString)
        try preview()
        try trend(minutes: [20,0], gaps: 0)
        try trend(minutes: [60,0], gaps: 1)
        try trend(minutes: [120,60,0], gaps: 2)
        try pins()
        precondition(!NSApp.windows.contains(where: \.isVisible))
        print("Checks", checks, "failures", failures)
        if failures > 0 { exit(1) }
    }
}
