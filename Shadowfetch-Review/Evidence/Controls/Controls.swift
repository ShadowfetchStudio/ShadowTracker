import AppKit
import SwiftUI
@testable import ShadowTrackerCore

// In-process AX only. Some SwiftUI elements implement these selectors without
// formal NSAccessibilityProtocol conformance, so use optional ObjC dispatch.
@MainActor struct Node {
    let object: AnyObject
    var role: String { object.accessibilityRole?()?.rawValue ?? "" }
    var label: String { object.accessibilityLabel?() ?? "" }
    // A menu cell may return an attributed string through this public selector.
    var title: String {
        let selector = NSSelectorFromString("accessibilityTitle")
        guard let obj = object as? NSObject, obj.responds(to: selector),
              let raw = obj.perform(selector)?.takeUnretainedValue() else { return "" }
        return (raw as? NSAttributedString)?.string ?? (raw as? String ?? "")
    }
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

@main @MainActor struct Controls {
    static var checks = 0, failures = 0
    static let root = URL(fileURLWithPath: CommandLine.arguments[1])
    static func check(_ ok: Bool, _ label: String) {
        checks += 1
        print(ok ? "PASS" : "FAIL", label)
        if !ok { failures += 1 }
    }
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        print(ProcessInfo.processInfo.operatingSystemVersionString)
        try gauge()
        let menu = DetachedMenu(try fixture([], usage: []))
        let title = "Find Local Accounts…"
        let action = menu.makeMenu().item(withTitle: title)
        check(action?.keyEquivalent == "l" && action?.keyEquivalentModifierMask == [.command, .option]
              && action?.action == #selector(DetachedMenu.menuScan) && action?.target === menu,
              "status menu assigns Option-Cmd-L to local discovery")
        menu.engine.settings.setPreview(true)
        check(menu.engine.isDemoMode && menu.makeMenu().item(withTitle: title) == nil, "preview omits discovery in status menu")
        menu.engine.settings.setPreview(false)
        try settings()
        try waitInSettings()
        precondition(!NSApp.windows.contains(where: \.isVisible))
        print("Checks", checks, "failures", failures)
        if failures > 0 { exit(1) }
    }
    static func fixture(_ profiles: [AccountProfile], usage: [Double]) throws -> UsageMonitorEngine {
        let folder = root.appendingPathComponent(UUID().uuidString)
        let store = ProfileStore(baseDirectory: folder)
        try store.saveProfiles(profiles)
        let history = UsageHistoryStore(baseDirectory: folder)
        let snapshots = zip(profiles, usage).map { p, used in
            var snapshot = UsageSnapshot(accountID: p.id, provider: p.provider, windows: [
                QuotaWindow(id: "session", title: "Session", usedPercent: used,
                            windowDurationSeconds: 18000, resetsAt: Date().addingTimeInterval(7200))
            ])
            snapshot.sourceFingerprint = p.authSource.readingFingerprint
            return snapshot
        }
        precondition(history.saveCachedSnapshots(Dictionary(uniqueKeysWithValues: snapshots.map { ($0.id, $0) })))
        return UsageMonitorEngine(profileStore: store, historyStore: history, probes: [:],
                                  deleteToken: { _ in fatalError("Unexpected secret operation") })
    }

    @MainActor final class Offscreen {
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
            RunLoop.main.run(until: Date().addingTimeInterval(0.18))
            host.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: bitmap)
            }
            precondition(!window.isVisible)
        }
        var nodes: [Node] { Node(object: host).tree }
        func dump(_ section: String) {
            print("[\(section)]")
            for node in nodes { print(node.summary) }
        }
        func item(_ label: String) -> Node? { nodes.first { $0.label == label } }
        func press(_ label: String) -> Bool {
            let ok = item(label)?.object.accessibilityPerformPress?() ?? false
            settle()
            return ok
        }
        func key(_ key: String, code: UInt16, command: Bool, option: Bool = false) -> Bool {
            var flags: NSEvent.ModifierFlags = command ? .command : []
            if option { flags.insert(.option) }
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags,
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: key, charactersIgnoringModifiers: key, isARepeat: false, keyCode: code)!
            let handled = window.performKeyEquivalent(with: event)
            settle()
            return handled
        }
    }

    private struct WaitingProbe: ProviderProbe {
        let kind: ProviderKind = .codex
        let deadline: Date
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            var item = UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                     state: .error(message: "Synthetic throttle"))
            item.retryAfter = deadline
            return item
        }
    }

    static func findTable(_ v: NSView) -> NSTableView? {
        if let table = v as? NSTableView { return table }
        for child in v.subviews { if let table = findTable(child) { return table } }
        return nil
    }

    static func waitInSettings() throws {
        let accounts = (0...1).map { AccountProfile(provider: .codex, label: "Draft \($0)", sortOrder: $0) }
        let folder = root.appendingPathComponent(UUID().uuidString)
        let store = ProfileStore(baseDirectory: folder)
        try store.saveProfiles(accounts)
        let history = UsageHistoryStore(baseDirectory: folder)
        var reading = UsageSnapshot(accountID: accounts[0].id, provider: .codex,
                                    windows: [QuotaWindow(id: "week", title: "Week", usedPercent: 18)])
        reading.sourceFingerprint = accounts[0].authSource.readingFingerprint
        precondition(history.saveCachedSnapshots([accounts[0].id: reading]))
        let deadline = Date(timeIntervalSince1970: ceil(Date().timeIntervalSince1970 + 3))
        let engine = UsageMonitorEngine(profileStore: store, historyStore: history,
                                        probes: [.codex: WaitingProbe(deadline: deadline)],
                                        deleteToken: { _ in fatalError("No credentials") })
        let panel = Offscreen(SettingsView(engine: engine, onSignInAccount: { _ in fatalError() },
                                          onEdit: { _ in fatalError() }, onFind: { fatalError() }, tab: .accounts))
        defer { panel.window.close() }
        func rowText(_ i: Int) -> String {
            guard let table = findTable(panel.host), table.numberOfRows > i,
                  let view = table.rowView(atRow: i, makeIfNecessary: true) else { return "" }
            let text = Node(object: view).tree.filter { $0.role == "AXStaticText" }.map(\.summary).joined(separator: " · ")
            print("Row", i + 1, text)
            return text
        }
        let idle = rowText(1)
        check(!engine.isRefreshing && !idle.contains("Checking") && idle.contains("No reading yet"),
              "idle row with no observations reports no reading")
        var done = false
        Task {
            for account in accounts { _ = await engine.verifyDraft(account) }
            done = true
        }
        while !done && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
        panel.settle()
        check(done && !engine.isRefreshing && engine.snapshots.count == 1 &&
              engine.snapshots[accounts[0].id]?.windows.first?.usedPercent == 18,
              "two failed drafts leave one actual reading intact")
        let date = deadline.formatted(date: .abbreviated, time: .standard)
        for i in accounts.indices {
            let text = rowText(i)
            check(Date() < deadline && text.contains(date) && !text.contains("Checking"),
                  "Settings reports the exact dashboard deadline for row \(i + 1)")
        }
        RunLoop.main.run(until: deadline.addingTimeInterval(0.45))
        panel.settle()
        let healthy = rowText(0), empty = rowText(1)
        check(healthy.contains("Tracking") && !healthy.contains(date), "healthy account resumes Tracking after wait")
        check(!empty.contains(date) && empty.contains("Retry in dashboard") && !empty.contains("Checking"),
              "draft-only row directs retry to the dashboard after expiry")
    }

    static func settings() throws {
        let accounts = (0...1).map { AccountProfile(provider: .codex, label: "Studio", sortOrder: $0) }
        let model = try fixture(accounts, usage: [0, 100])
        var edits: [UUID?] = []
        var finds = 0
        let panel = Offscreen(SettingsView(engine: model, onSignInAccount: { _ in fatalError() },
                                          onEdit: { edits.append($0?.id) }, onFind: { finds += 1 }, tab: .accounts))
        defer { panel.window.close() }
        func row(_ i: Int) -> [Node] {
            guard let table = findTable(panel.host), table.numberOfRows > i,
                  let view = table.rowView(atRow: i, makeIfNecessary: true) else { return [] }
            return Array(Node(object: view).tree.dropFirst())
        }
        func press(_ i: Int, _ prefix: String) -> Bool {
            let button = row(i).first { $0.role == "AXButton" && $0.label.hasPrefix(prefix) }
            let ok = button?.object.accessibilityPerformPress?() ?? false
            panel.settle()
            return ok
        }
        panel.dump("accounts")
        check(panel.nodes.contains { $0.value.contains("Move Up or Move Down") }, "keyboard reorder guidance")
        let plain = panel.key("f", code: 3, command: true)
        check(!plain && finds == 0, "Cmd-F alone does not start discovery")
        check(!panel.key("l", code: 37, command: true) && finds == 0, "Cmd-L alone does not start discovery")
        let modified = panel.key("l", code: 37, command: true, option: true)
        check(modified && finds == 1 && edits.isEmpty,
              "Option-Cmd-L starts only discovery in Accounts")
        for i in 0...1 {
            let items = row(i)
            for item in items { print(item.summary) }
            for item in items where ["AXMenuButton","AXStaticText"].contains(item.role) {
                print("    label=[\(item.label)] title=[\(item.title)] value=[\(item.value)] help=[\(item.help)]")
            }
            let name = "Codex, Studio, Auto-detected, row \(i+1)"
            check(items.contains { $0.role == "AXStaticText" && [$0.label, $0.value].contains(name) }, "row \(i+1) named static text")
            check(items.contains { $0.role == "AXMenuButton" && $0.title == "More actions for \(name)" &&
                  $0.help == $0.title }, "row \(i+1) More menu exposes matching target in AXTitle and AXHelp")
            for action in ["Pause", "Edit"] {
                check(items.contains { $0.role == "AXButton" && $0.label == "\(action) \(name)" }, "\(action) includes row \(i+1)")
            }
        }
        check(panel.key("n", code: 45, command: true) && edits == [nil], "Cmd-N requests a new account")
        check(press(1,"Edit ") && edits == [nil, accounts[1].id], "Edit targets the second duplicate")
        check(press(1,"Pause ") && model.profiles.map(\.isEnabled) == [true,false], "Pause targets the second duplicate")
        check(press(1,"Resume ") && model.profiles.map(\.isEnabled) == [true,true], "Resume restores the second duplicate")
        let display = Offscreen(SettingsView(engine: model, onSignInAccount: { _ in fatalError() },
                                            onEdit: { _ in fatalError() }, onFind: { fatalError() }, tab: .display))
        defer { display.window.close() }
        display.dump("display")
        func privacyControl() -> Node? {
            let title = "Hide account details on the dashboard"
            let nodes = display.nodes
            if let box = nodes.first(where: { $0.role == "AXCheckBox" && $0.label == title }) {
                return box
            }
            guard let index = nodes.firstIndex(where: { $0.value == title }),
                  let box = nodes.dropFirst(index + 1).first, box.role == "AXCheckBox" else { return nil }
            return box
        }
        if let toggle = privacyControl() {
            check(toggle.value == "0" && !model.settings.privateDashboard, "privacy starts off")
            for expected in [true, false] {
                guard let control = privacyControl() else {
                    check(false, "missing privacy control")
                    break
                }
                let result = control.object.accessibilityPerformPress?() ?? false
                display.settle()
                let button = DetachedGauge(model).render()
                let expectedName = expected ? "Codex 2" : "Codex 2 · Studio"
                check(result, "Privacy AXPress reports success for setting \(expected)")
                print(result ? "INFO" : "WARN", "Privacy AXPress returned", result, "setting",model.settings.privateDashboard,
                      "tooltip", button.toolTip ?? "nil")
                check(model.settings.privateDashboard == expected && button.toolTip == "\(expectedName) · Session · 0% left"
                      && button.accessibilityValue() as? String == button.toolTip &&
                      row(1).contains { $0.role == "AXStaticText" && $0.summary.contains("Studio") },
                      "privacy state \(expected) matches tooltip and AX value while Settings retains name")
            }
        } else { check(false, "privacy toggle present") }
        let removal = Offscreen(InlineRemoval(engine: model, account: accounts[1]))
        defer { removal.window.close() }
        removal.dump("inline confirmation excerpt")
        check(removal.nodes.contains { $0.value.hasPrefix("Row 2 · Codex · Auto-detected") }, "second duplicate identified in confirmation")
        check(removal.key("\r", code: 36, command: false) && model.profiles == accounts, "Return preserves both profiles")
        check(removal.press("Cancel") && model.profiles == accounts, "Cancel preserves both profiles")
        check(removal.press("Remove Account") && model.profiles == [accounts[0]] && model.snapshots[accounts[1].id] == nil,
              "explicit removal affects only the second synthetic account")
        let replacement = AccountProfile(provider: .codex, label: "Different", sortOrder: 1)
        check(model.addProfile(replacement) && removal.press("Remove Account") && model.profiles == [accounts[0],replacement],
              "stale removal callback cannot delete the replacement")
    }

    // Draw a fresh template into a transparent RGBA surface at 4 pixels per point.
    static func mask(_ image: NSImage, dark: Bool) -> [UInt8] {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 72, pixelsHigh: 72,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)!
        appearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            let context = NSGraphicsContext(bitmapImageRep: rep)!
            NSGraphicsContext.current = context
            context.cgContext.clear(CGRect(x: 0, y: 0, width: 72, height: 72))
            context.cgContext.scaleBy(x: 4, y: 4)
            image.draw(in: NSRect(x: 0, y: 0, width: 18, height: 18))
            NSGraphicsContext.restoreGraphicsState()
        }
        return (0..<5184).map { i in
            UInt8((rep.colorAt(x: i % 72, y: i / 72)!.alphaComponent * 255).rounded())
        }
    }
    static func gauge() throws {
        let profile = AccountProfile(provider: .codex, label: "Studio", accountIdentifier: "demo@studio.invalid")
        let models = try [[], [0.0], [100.0]].map { try fixture([profile], usage: $0) }
        for dark in [false,true] {
            let scheme = dark ? "dark" : "light"
            var reference = [String:[UInt8]]()
            for mode in DisplayPercentageMode.allCases {
                for style in [MenuBarStyle.iconOnly, .iconAndLowest] {
                    for (i, model) in models.enumerated() {
                        model.settings.percentageMode = mode
                        model.settings.menuBarStyle = style
                        let button = DetachedGauge(model).render()
                        let missing = i == 0
                        let full = (mode == .used && i == 2) || (mode == .remaining && i == 1)
                        let state = missing ? "missing" : full ? "full" : "zero"
                        let amount = full ? "100%" : "0%"
                        let title = style == .iconOnly ? "" : missing ? " –" : " \(amount)"
                        let unit = mode == .used ? "used" : "left"
                        let expected = missing ? "No current quota. Open ShadowTracker to check accounts." :
                            "Studio · Session · \(amount) \(unit)"
                        let image = button.image!
                        let pixels = mask(image, dark: dark)
                        let matches = reference[state] == nil || reference[state] == pixels
                        reference[state] = pixels
                        let subject = "\(scheme) \(mode.rawValue) \(style.rawValue) \(state)"
                        check(image.isTemplate && image.size == NSSize(width: 18,height: 18) && matches &&
                              button.attributedTitle.string == title && button.toolTip == expected &&
                              button.accessibilityLabel() == "ShadowTracker" && button.accessibilityValue() as? String == expected,
                              subject + " | " + (button.accessibilityValue() as? String ?? "nil"))
                    }
                }
            }
            for state in ["missing","zero","full"] {
                let pixels = reference[state]!
                var centerW = Set<Int>(), centerH = Set<Int>(), arcCount = 0
                for (i, alpha) in pixels.enumerated() where alpha > 180 {
                    let x = i % 72, y = i / 72
                    if (20..<52).contains(x) && (20..<52).contains(y) {
                        centerW.insert(x)
                        centerH.insert(y)
                    } else { arcCount += 1 }
                }
                let shape = state == "missing" ? centerW.count > 2 * centerH.count :
                    centerW.count > 0 && abs(centerW.count - centerH.count) <= 2
                check(shape && (state == "full" ? arcCount > 600 : arcCount == 0),
                      "\(scheme) \(state) central mark \(centerW.count)×\(centerH.count) px, opaque arc pixels \(arcCount)")
            }
        }
    }
}
