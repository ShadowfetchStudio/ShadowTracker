import SwiftUI
import AppKit
#if CANDIDATE
@testable import ShadowTrackerCore
#else
import ShadowTrackerCore
#endif

struct FixtureProbe: ProviderProbe {
    let kind: ProviderKind = .codex
    func fetchUsage(for p: AccountProfile) async -> UsageSnapshot {
        UsageSnapshot(accountID: p.id, provider: p.provider, planName: "Pro", windows: [
            QuotaWindow(id: "s", title: "5-Hour Session", usedPercent: 67, windowDurationSeconds: 18000, resetsAt: Date().addingTimeInterval(2*3600)),
            QuotaWindow(id: "w", title: "Weekly", usedPercent: 12, windowDurationSeconds: 604800, resetsAt: Date().addingTimeInterval(3*86400))])
    }
}

@main @MainActor
struct Review {
    static func main() async throws {
        let _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        let base = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let path = base.appendingPathComponent(UUID().uuidString)
        let profiles = ProfileStore(baseDirectory: path)
        let history = UsageHistoryStore(baseDirectory: path)
        let empty = UsageMonitorEngine(profileStore: profiles, historyStore: history, probes: [:])
        precondition(empty.profiles.isEmpty)
        let accounts = (0..<12).map { AccountProfile(provider: .codex, label: "Codex · Project \($0)", sortOrder: $0) }
        try profiles.saveProfiles(accounts)
        let engine = UsageMonitorEngine(profileStore: profiles, historyStore: history, probes: [.codex: FixtureProbe()])
        var elapsed: [Double] = []
        for _ in 0..<11 {
            let start = Date()
            await engine.refreshAll(force: true)
            elapsed.append(Date().timeIntervalSince(start) * 1000)
        }
        precondition(engine.snapshots.count == 12)
        print("12-account refresh ms", elapsed, "median",elapsed.sorted()[5])
        let demoDir = path.appendingPathComponent("demo")
        let demoStore = ProfileStore(baseDirectory: demoDir)
        try demoStore.saveSettings(AppSettings(forceDemoMode:true))
        let demo = UsageMonitorEngine(profileStore: demoStore,historyStore: UsageHistoryStore(baseDirectory: demoDir), probes: [:])
        await demo.refreshAll()
        let pausedDir = path.appendingPathComponent("paused")
        let pausedStore = ProfileStore(baseDirectory: pausedDir)
        var pausedProfile = accounts.first!
        pausedProfile.isEnabled = false
        try pausedStore.saveProfiles([pausedProfile])
        let paused = UsageMonitorEngine(profileStore: pausedStore, historyStore: UsageHistoryStore(baseDirectory: pausedDir), probes: [:])
        let failedDir = path.appendingPathComponent("failure")
        let fStore = ProfileStore(baseDirectory: failedDir)
        let fHistory = UsageHistoryStore(baseDirectory: failedDir)
        let fProfiles = [AccountProfile(provider: .codex, label: "Studio production account with an especially long name"),
                         AccountProfile(provider: .antigravity, label: "Work", sortOrder: 1)]
        try fStore.saveProfiles(fProfiles)
        var previous = await FixtureProbe().fetchUsage(for: fProfiles[0])
        previous.fetchedAt = Date().addingTimeInterval(-3600)
        previous.state = .error(message: "Couldn’t reach Codex. Check your connection and refresh.")
        let missing = UsageSnapshot(accountID: fProfiles[1].id, provider: .antigravity,
                                    state: .authRequired(message: "Choose your Antigravity profile in Edit Account."))
        #if CANDIDATE
        previous.sourceFingerprint = fProfiles[0].authSource.readingFingerprint
        var taggedMissing = missing
        taggedMissing.sourceFingerprint = fProfiles[1].authSource.readingFingerprint
        precondition(fHistory.saveCachedSnapshots([previous.id: previous, taggedMissing.id: taggedMissing]))
        #else
        precondition(fHistory.saveCachedSnapshots([previous.id: previous, missing.id: missing]))
        #endif
        let failed = UsageMonitorEngine(profileStore: fStore, historyStore: fHistory, probes: [:])
        for dark in [false,true] {
            func render<V: View>(_ view: V, _ name:String) throws {
                let host = NSHostingView(rootView: view.background(Color(nsColor:.windowBackgroundColor)).environment(\.colorScheme, dark ? .dark : .light))
                host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
                let size = host.fittingSize
                let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),styleMask:[.borderless],backing:.buffered,defer:false)
                window.appearance = host.appearance
                window.isReleasedWhenClosed = false
                window.contentView = host
                host.frame = NSRect(origin:.zero,size:size)
                host.layoutSubtreeIfNeeded()
                window.displayIfNeeded()
                guard let image = host.bitmapImageRepForCachingDisplay(in:host.bounds) else { fatalError() }
                host.cacheDisplay(in: host.bounds,to:image)
                let data = image.representation(using:.png,properties:[:])!
                print(name,size,data.count)
                try data.write(to:base.appendingPathComponent(name + (dark ? "-dark" : "-light") + ".png"))
                window.close()
            }
            for (name, model) in [("welcome",empty),("demo",demo),("many",engine),("paused",paused),("failure",failed)] {
                try render(PopoverDashboardView(engine:model,onOpenSettings:{},onAddAccount:{},onEditAccount:{ _ in },onSignInAccount:{ _ in },onQuit:{}),name)
            }
            #if CANDIDATE
            demo.settings.percentageMode = .used
            try render(PopoverDashboardView(engine:demo,onOpenSettings:{},onAddAccount:{},onEditAccount:{ _ in },onSignInAccount:{ _ in },onQuit:{}),"used")
            demo.settings.percentageMode = .remaining
            engine.settings.privateDashboard = true
            try render(PopoverDashboardView(engine:engine,onOpenSettings:{},onAddAccount:{},onEditAccount:{ _ in },onSignInAccount:{ _ in },onQuit:{}),"private")
            engine.settings.privateDashboard = false
            for (name, tab) in [("accounts", SettingsView.Tab.accounts), ("display", .display), ("general", .general), ("help", .help)] {
                try render(SettingsView(engine:engine, onSignInAccount: { _ in },onEdit:{_ in}, onFind:{},tab:tab), name)
            }
            let settings = demo.settings
            let rows = DashboardAccount.rows(profiles: demo.displayedProfiles, snapshots: demo.snapshots, privateMode: false,
                                               filter: .antigravity, search: "", grouping: .byProvider, now: Date())
            if let row = rows.first {
                try render(AccountCardView(row:row, samples:demo.history[row.id] ?? [],settings:settings, now:Date(),
                                           demo:true, isExpanded:true,onToggleExpand:{},onRefresh:{},onSignIn:{},onTogglePin:{},onEdit:{})
                    .frame(width:360).padding(10), "expanded")
            }
            #endif
            try render(AddEditAccountSheet(engine:empty,onSave:{_ in},onSignIn:{_ in},onCancel:{}),"add")
        }
    }
}
