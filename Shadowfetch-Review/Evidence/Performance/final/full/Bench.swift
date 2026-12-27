import Foundation
import ShadowTrackerCore

private struct OfflineProbe: ProviderProbe {
    let kind: ProviderKind = .codex

    func reading(_ profile: AccountProfile, at date: Date, used: Double) -> UsageSnapshot {
        let window = QuotaWindow(id: "session", title: "Fixture", usedPercent: used,
                                 windowDurationSeconds: 18_000, resetsAt: date.addingTimeInterval(3600))
        return UsageSnapshot(accountID: profile.id, provider: kind,
                             accountEmail: profile.accountIdentifier, windows: [window],
                             fetchedAt: date, sourceLabel: "Fixture")
    }

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        reading(profile, at: Date(), used: 42)
    }
}

@main
@MainActor
struct Bench {
    static let depth = 144

    static func seed(_ root: URL, count: Int) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        let profiles = (0..<count).map { i in
            AccountProfile(id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", i))!,
                           provider: .codex, label: "Fixture \(i)",
                           accountIdentifier: "fixture\(i)@example.invalid",
                           authSource: .customDirectory(path: root.appendingPathComponent("empty").path),
                           isPinnedToMenuBar: i == 0, sortOrder: i)
        }
        let store = ProfileStore(baseDirectory: root)
        try store.saveProfiles(profiles)
        try store.saveSettings(AppSettings(showDemoDataWhenEmpty: false))
        let history = UsageHistoryStore(baseDirectory: root)
        let now = Date()
        let samples = (1...depth).reversed().map {
            UsageSample(timestamp: now.addingTimeInterval(600 - 1200 * Double($0)),
                        primaryUsedPercent: 30, paceZone: .healthy)
        }
        let probe = OfflineProbe()
        history.saveHistory(Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, samples) }))
        history.saveCachedSnapshots(Dictionary(uniqueKeysWithValues: profiles.map {
            ($0.id, probe.reading($0, at: samples.last!.timestamp, used: 30))
        }))
        precondition(store.loadProfiles() == profiles && history.loadHistory().count == count
                     && history.loadCachedSnapshots().count == count)
    }

    static func open(_ root: URL) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                           historyStore: UsageHistoryStore(baseDirectory: root),
                           probes: [.codex: OfflineProbe()])
    }

    static func verify(_ engine: UsageMonitorEngine, count: Int, refreshed: Bool) {
        let expected: Double = refreshed ? 42 : 30
        precondition(!engine.isRefreshing && engine.profiles.count == count
                     && engine.history.count == count && engine.snapshots.count == count)
        for profile in engine.profiles {
            let snapshot = engine.snapshots[profile.id]
            let history = engine.history[profile.id]
            precondition(snapshot?.state == .ok && snapshot?.primaryWindow?.usedPercent == expected
                         && history?.count == min(144, depth + (refreshed ? 1 : 0))
                         && history?.last?.primaryUsedPercent == expected)
        }
    }

    static func tick() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

    static func main() async throws {
        let args = CommandLine.arguments
        let base = URL(fileURLWithPath: args[2], isDirectory: true)
        let count = Int(args[3])!
        let runs = Int(args[4])!
        precondition(count > 0 && runs > 0)
        for i in 1...runs {
            let root = base.appendingPathComponent("store-\(i)", isDirectory: true)
            if args[1] == "seed" {
                try seed(root, count: count)
                continue
            }
            precondition(args[1] == "measure")
            // Avoid the old engine's default discovery path even if a fixture is missing.
            precondition(ProfileStore(baseDirectory: root).loadProfiles().count == count)
            let start = tick()
            var engine: UsageMonitorEngine? = open(root)
            let constructed = tick() - start
            verify(engine!, count: count, refreshed: false)
            let begin = tick()
            await engine!.refreshAll()
            let refreshed = tick() - begin
            verify(engine!, count: count, refreshed: true)
            engine = nil
            let reload = tick()
            let next = open(root)
            let reopened = tick() - reload
            verify(next, count: count, refreshed: true)
            print("\(i),\(constructed),\(refreshed),\(reopened)")
        }
    }
}
