import Foundation
import ShadowTrackerCore

private struct ConflictingReading: ProviderProbe {
    let kind = ProviderKind.codex
    let date: Date

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: profile.accountIdentifier,
                      windows: [QuotaWindow(id: "session", title: "Fixture", usedPercent: 91)],
                      fetchedAt: date, sourceLabel: "Fixture")
    }
}

@main @MainActor
struct Observation {
    static func main() async throws {
        let args = CommandLine.arguments
        let root = URL(fileURLWithPath: args[1], isDirectory: true)
        let depth = Int(args[2])!
        let delta = Double(args[3])!
        let profile = ProfileStore(baseDirectory: root).loadProfiles()[0]
        let disk = UsageHistoryStore(baseDirectory: root)
        guard let saved = disk.loadCachedSnapshots()[profile.id] else { fatalError("Missing fixture") }
        precondition(saved.primaryWindow?.usedPercent == 42)
        let incoming = saved.fetchedAt.addingTimeInterval(delta)
        let expectedDate = delta > 0 ? incoming : saved.fetchedAt
        let expectedUsage = delta > 0 ? 91.0 : 42.0
        func open() -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                               historyStore: UsageHistoryStore(baseDirectory: root),
                               probes: [.codex: ConflictingReading(date: incoming)],
                               deleteToken: { _ in false })
        }
        func verify(_ state: UsageMonitorEngine) {
            precondition(state.profiles.count == 48)
            precondition(state.history[profile.id]?.count == depth)
            precondition(state.history[profile.id]?.last?.timestamp == expectedDate)
            precondition(state.history[profile.id]?.last?.primaryUsedPercent == expectedUsage)
            precondition(state.snapshots[profile.id]?.fetchedAt == expectedDate)
            precondition(state.snapshots[profile.id]?.primaryWindow?.usedPercent == expectedUsage)
            precondition(state.persistenceError == nil)
            state.stop()
        }
        let engine = open()
        await engine.refreshAccount(profile)
        verify(engine)
        verify(open())
        verify(open())
        print("Depth \(depth), offset \(delta) s, quota and trend \(expectedUsage)% after two reopens")
    }
}
