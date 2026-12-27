import Foundation
import ShadowTrackerCore

private struct Fixture: ProviderProbe {
    let kind: ProviderKind = .codex
    let usage: Double

    func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        UsageSnapshot(accountID: profile.id, provider: kind,
                      accountEmail: profile.accountIdentifier,
                      windows: [QuotaWindow(id: "session", title: "Fixture", usedPercent: usage)],
                      fetchedAt: Date(), sourceLabel: "Fixture")
    }
}

@main @MainActor
struct Restore {
    static func open(_ root: URL, _ used: Double) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                           historyStore: UsageHistoryStore(baseDirectory: root),
                           probes: [.codex: Fixture(usage: used)],
                           deleteToken: { _ in false })
    }

    static func files(_ root: URL) throws -> [Data] {
        try ["settings.json", "accounts.json", "history_48h.json", "snapshot_cache.json"].map {
            try Data(contentsOf: root.appendingPathComponent($0))
        }
    }

    static func main() async throws {
        let args = CommandLine.arguments
        let root = URL(fileURLWithPath: args[1], isDirectory: true)
        let scenario = args[2]
        let depth = Int(args[3])!
        let stale = open(root, 61)
        let row = stale.profiles[0]
        let sibling = stale.profiles[1]
        precondition(stale.profiles.count == 48)
        if scenario == "legacy" {
            precondition(stale.snapshots[row.id] == nil && stale.history[row.id] == nil)
            await stale.refreshAccount(row)
        } else {
            precondition(stale.snapshots[row.id]?.primaryWindow?.usedPercent == 42)
            precondition(stale.history[row.id]?.count == depth)
            let latest = open(root, 73)
            if scenario == "redirect" {
                var changed = row
                changed.authSource = .customDirectory(path: root.appendingPathComponent("new").path)
                let profiles = [changed] + Array(latest.profiles.dropFirst())
                try ProfileStore(baseDirectory: root).saveProfiles(profiles)
                let saved = try files(root)
                await stale.refreshAccount(row)
                stale.stop()
                let after = try files(root)
                precondition(after == saved && stale.persistenceError != nil)
                let current = open(root, 61)
                precondition(current.snapshots[row.id] == nil && current.history[row.id] == nil)
                precondition(current.history[sibling.id]?.count == depth)
                await current.refreshAccount(changed)
                current.stop()
            } else {
                precondition(scenario == "sibling")
                await latest.refreshAccount(sibling)
                latest.stop()
                await stale.refreshAccount(row)
                precondition(stale.persistenceError == nil)
            }
        }
        stale.stop()
        for _ in 0..<2 {
            let state = open(root, 77)
            precondition(state.snapshots[row.id]?.primaryWindow?.usedPercent == 61)
            precondition(state.history[row.id]?.last?.primaryUsedPercent == 61)
            if scenario == "sibling" {
                precondition(state.snapshots[sibling.id]?.primaryWindow?.usedPercent == 73)
                precondition(state.history[sibling.id]?.last?.primaryUsedPercent == 73)
                precondition(state.history[sibling.id]?.count == depth)
                precondition(state.history[row.id]?.count == depth)
            } else {
                precondition(state.history[row.id]?.count == 1)
                if scenario == "redirect" {
                    precondition(state.snapshots[sibling.id]?.primaryWindow?.usedPercent == 42)
                    precondition(state.history[sibling.id]?.count == depth)
                } else {
                    precondition(state.snapshots[sibling.id] == nil)
                }
            }
            state.stop()
        }
        print("Passed " + scenario + " with 48 accounts at output depth " + String(depth) + " and two reopens")
    }
}
