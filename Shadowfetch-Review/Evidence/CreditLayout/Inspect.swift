import AppKit
@testable import ShadowTrackerCore
import SwiftUI

@main @MainActor struct CreditLayout {
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        let destination = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        precondition(destination.path.contains("/scratch/") && destination.lastPathComponent.hasPrefix("credit."))
        var failures = 0
        for privacy in [false, true] {
            for (kind, waiting, stale) in [("current", false, false), ("waiting", true, false),
                                            ("stale", false, true), ("both", true, true)] {
                let name = kind + (privacy ? "-private" : "-public")
                let storeDirectory = destination.appendingPathComponent(UUID().uuidString)
                let store = ProfileStore(baseDirectory: storeDirectory)
                let profile = AccountProfile(provider: .codex, label: "Fixture")
                try store.saveProfiles([profile])
                let history = UsageHistoryStore(baseDirectory: storeDirectory)
                var snapshot = UsageSnapshot(accountID: profile.id, provider: .codex,
                                             credits: CreditsInfo(remainingUSD: 7.50),
                                             fetchedAt: Date().addingTimeInterval(stale ? -3600 : -600))
                snapshot.sourceFingerprint = profile.authSource.readingFingerprint
                snapshot.retryAfter = Date().addingTimeInterval(waiting ? 120 : -10)
                precondition(history.saveCachedSnapshots([profile.id: snapshot]))
                let engine = UsageMonitorEngine(profileStore: store, historyStore: history, probes: [:],
                                                deleteToken: { _ in fatalError() })
                precondition(engine.persistenceError == nil)
                engine.settings.privateDashboard = privacy
                let view = PopoverDashboardView(engine: engine, onOpenSettings: {}, onAddAccount: {},
                    onEditAccount: { _ in }, onSignInAccount: { _ in }, onQuit: {})
                    .environment(\.colorScheme, privacy ? .dark : .light)
                let host = NSHostingView(rootView: view)
                host.appearance = NSAppearance(named: privacy ? .darkAqua : .aqua)
                let rect = NSRect(origin: .zero, size: host.fittingSize)
                let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
                window.appearance = host.appearance
                window.isReleasedWhenClosed = false
                window.contentView = host
                host.frame = rect
                RunLoop.main.run(until: Date().addingTimeInterval(0.20))
                host.layoutSubtreeIfNeeded()
                window.displayIfNeeded()
                let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
                host.cacheDisplay(in: host.bounds, to: bitmap)
                try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent(name + ".png"))
                let scroll = findScroll(host)!
                let viewport = scroll.contentView.bounds.height
                let document = scroll.documentView!.frame.height
                let fits = document <= viewport + 0.5 && viewport <= 406 && (kind != "current" || viewport == 110)
                if !fits { failures += 1 }
                print(fits ? "PASS" : "FAIL", name, "viewport", viewport, "document", document, "extra", document - viewport)
                precondition(!window.isVisible)
                window.close()
            }
        }
        print("Cases 8 failures", failures)
        if failures > 0 { exit(1) }
    }
    static func findScroll(_ view: NSView) -> NSScrollView? {
        if let scroll = view as? NSScrollView { return scroll }
        for child in view.subviews {
            if let scroll = findScroll(child) { return scroll }
        }
        return nil
    }
}
