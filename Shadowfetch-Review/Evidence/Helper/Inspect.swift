import AppKit
import ShadowTrackerCore
import SwiftUI

@main @MainActor struct Inspect {
    private static func contents(_ item: AnyObject) -> [String] {
        let value: (() -> Any?)? = item.accessibilityValue
        var result = [item.accessibilityLabel?(), value?() as? String].compactMap { $0 }
        for child in item.accessibilityChildren?() ?? [] { result += contents(child as AnyObject) }
        return result
    }

    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
        let destination = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        precondition(destination.path.contains("/scratch/") && destination.lastPathComponent.hasPrefix("helper."))
        precondition(!FileManager.default.fileExists(atPath: destination.appendingPathComponent("accounts.json").path))
        let present = CommandLine.arguments[1] == "present"
        precondition((Bundle.main.url(forResource: "claude-statusline", withExtension: "py") != nil) == present)
        let store = ProfileStore(baseDirectory: destination)
        let accounts = [AccountProfile(provider: .claude, label: "Default"),
                        AccountProfile(provider: .claude, label: "Custom", authSource: .customDirectory(path: "/fixture/team"))]
        try store.saveProfiles(accounts)
        let model = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: destination),
                                       probes: [:], deleteToken: { _ in fatalError() })
        var failures = 0
        for account in accounts {
            for dark in [false, true] {
                let edit = AddEditAccountSheet(engine: model, existingProfile: account, onSave: { _ in fatalError() },
                                              onSignIn: { _ in fatalError() }, onCancel: {})
                let host = NSHostingView(rootView: edit.environment(\.colorScheme, dark ? .dark : .light))
                host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                let rect = NSRect(origin: .zero, size: host.fittingSize)
                let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
                window.appearance = host.appearance
                window.isReleasedWhenClosed = false
                window.contentView = host
                host.frame = rect
                RunLoop.main.run(until: Date().addingTimeInterval(0.18))
                host.layoutSubtreeIfNeeded()
                window.displayIfNeeded()
                let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
                host.cacheDisplay(in: host.bounds, to: bitmap)
                let name = account.label + (dark ? "-dark" : "-light")
                try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent(name + ".png"))
                let text = contents(host).joined(separator: " | ")
                print(name, text)
                let buttons = text.contains("Copy Command") && text.contains("Reveal in Finder") && text.contains("Requires Python 3")
                let ready = buttons && text.contains("Save your previous Claude Code status line")
                    && text.contains("statusLine.type to command") && text.contains("paste the copied command into statusLine.command")
                    && text.contains("response with usage limits")
                let missing = !text.contains("Copy Command") && !text.contains("Reveal in Finder") &&
                    !text.contains("statusLine.command") && !text.contains("statusLine.type") && text.contains("Open the bundled ShadowTracker app")
                let valid = (present ? ready : missing) && text.contains(ClaudeProbe.usageFileName)
                if !valid { failures += 1 }
                print(valid ? "PASS" : "FAIL", CommandLine.arguments[1], name)
                precondition(!window.isVisible)
                window.close()
            }
        }
        print(CommandLine.arguments[1], "checks 4 failures", failures)
        if failures != 0 { exit(1) }
    }
}
