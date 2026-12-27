import Foundation
import ShadowTrackerCore

private struct SyntheticProbe: ProviderProbe {
    let kind = ProviderKind.codex
    let instant: Date

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: profile.accountIdentifier,
                      windows: [QuotaWindow(id: "fixture", title: "Fixture", usedPercent: 91)],
                      fetchedAt: instant, sourceLabel: "Fixture")
    }
}

private struct Cache: Decodable {
    struct Item: Decodable {
        let accountID: UUID
        let fetchedAt: Date
        let observationFraction: Double?
        var observation: Date {
            fetchedAt.addingTimeInterval(observationFraction ?? 0)
        }
    }
    let readings: [Item]
}

@main @MainActor
struct Restore {
    static func main() async throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let depth = Int(CommandLine.arguments[2])!
        let instant = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 0.125)
        func open() -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                               historyStore: UsageHistoryStore(baseDirectory: root),
                               probes: [.codex: SyntheticProbe(instant: instant)], deleteToken: { _ in false })
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bytes = try Data(contentsOf: root.appendingPathComponent("snapshot_cache.json"))
        let saved = try decoder.decode(Cache.self, from: bytes)
        let observations = Dictionary(uniqueKeysWithValues: saved.readings.map { ($0.accountID, $0.observation) })
        let engine = open()
        precondition(engine.profiles.count == 48 && observations.count == 48)
        let first = engine.profiles[0]
        for profile in engine.profiles {
            let id = profile.id
            precondition(engine.snapshots[id]?.fetchedAt == observations[id])
            precondition(engine.snapshots[id]?.primaryWindow?.usedPercent == 42)
            if id == first.id {
                precondition(engine.history[id]?.isEmpty ?? true)
            } else {
                precondition(engine.history[id]?.count == depth)
                precondition(engine.history[id]?.last?.timestamp == observations[id])
            }
        }
        await engine.refreshAccount(first)
        precondition(engine.persistenceError == nil)
        engine.stop()
        for _ in 0..<2 {
            let state = open()
            precondition(state.profiles.count == 48)
            for profile in state.profiles {
                let id = profile.id
                let expected = id == first.id ? instant : observations[id]!
                precondition(state.snapshots[id]?.fetchedAt == expected)
                precondition(state.history[id]?.last?.timestamp == expected)
                if id == first.id {
                    precondition(state.snapshots[id]?.primaryWindow?.usedPercent == 91)
                    precondition(state.history[id]?.map(\.primaryUsedPercent) == [91])
                } else {
                    precondition(state.history[id]?.count == depth)
                    precondition(state.snapshots[id]?.primaryWindow?.usedPercent == 42)
                }
            }
            state.stop()
        }
        print("Passed, 48 profiles and two reopens at retained depth \(depth)")
    }
}
