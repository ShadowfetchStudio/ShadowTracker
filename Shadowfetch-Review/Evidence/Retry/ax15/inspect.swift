import AppKit
import SwiftUI
import ShadowTrackerCore

@main @MainActor struct Inspect {
    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        let destination = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        precondition(destination.path.contains("/scratch/") && destination.lastPathComponent.hasPrefix("ax15."))
        precondition(!FileManager.default.fileExists(atPath: destination.appendingPathComponent("accounts.json").path))
        let store = ProfileStore(baseDirectory: destination)
        let claude = AccountProfile(provider: .claude, label: "Fixture")
        try store.saveProfiles([claude])
        let model = UsageMonitorEngine(profileStore: store, historyStore: UsageHistoryStore(baseDirectory: destination),
                                       probes: [:], deleteToken: { _ in fatalError() })
        let edit = AddEditAccountSheet(engine: model, existingProfile: claude, onSave: { _ in fatalError() },
                                        onSignIn: { _ in fatalError() }, onCancel: {})
        try capture(edit, "claude")
        let now = Date()
        let deadline = now.addingTimeInterval(120)
        let account = AccountProfile(provider: .codex, label: "Fixture")
        for hidden in [true, false] {
            var settings = AppSettings()
            settings.privateDashboard = hidden
            for minutes in [10, 60] {
                var snapshot = UsageSnapshot(accountID: account.id, provider: .codex,
                                             credits: CreditsInfo(remainingUSD: 7.5),
                                             fetchedAt: now.addingTimeInterval(Double(-minutes * 60)))
                snapshot.retryAfter = deadline
                let row = DashboardAccount.rows(profiles: [account], snapshots: [account.id: snapshot], privateMode: hidden,
                                                filter: nil, search: "", grouping: .customOrder, now: now)[0]
                let card = AccountCardView(row: row, samples: [], settings: settings, now: now, demo: false, isExpanded: false,
                                           onToggleExpand: {}, onRefresh: {}, onSignIn: {}, onTogglePin: {}, onEdit: {})
                try capture(card.frame(width: 372).padding(12), "codex-\(minutes)m-\(hidden ? "private" : "public")", dark: hidden)
            }
        }
    }
    private static func capture<V: View>(_ content: V, _ name: String, dark: Bool = false) throws {
        let host = NSHostingView(rootView: content.background(Color(nsColor: .windowBackgroundColor))
            .environment(\.colorScheme, dark ? .dark : .light))
        host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let rect = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = host.appearance
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.frame = rect
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let data = bitmap.representation(using:.png,properties:[:])!
        try data.write(to: URL(fileURLWithPath: name + ".png"))
        print(name, host.frame.size, data.count)
        precondition(!window.isVisible)
        window.close()
    }
}
