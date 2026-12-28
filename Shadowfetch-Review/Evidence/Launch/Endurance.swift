import Foundation
import ShadowTrackerCore

// Compile with the release core. Run from an empty disposable workspace folder.
// No external accounts, authentication or network probes are permitted.
@main @MainActor
struct Endurance {
    static func main() async throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let store = root.appendingPathComponent("fixture")
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: false)
        let profiles = ProfileStore(baseDirectory: store)
        let disk = UsageHistoryStore(baseDirectory: store)
        let rows = try (0..<2).map { index in
            let folder = store.appendingPathComponent("source-\(index)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            return AccountProfile(provider: .claude, label: "Fixture \(index)",
                                  authSource: .customDirectory(path: folder.path), sortOrder: index)
        }
        try profiles.saveProfiles(rows)
        try profiles.saveSettings(AppSettings(refreshIntervalSeconds: 30))
        let engine = UsageMonitorEngine(profileStore: profiles, historyStore: disk,
                                        probes: [.claude: ClaudeProbe()],
                                        deleteToken: { _ in fatalError("Unexpected Keychain operation") })
        let start = Date()
        var iteration = 0
        defer { engine.stop() }
        repeat {
            let now = Int(Date().timeIntervalSince1970)
            for (index, row) in rows.enumerated() {
                guard case .customDirectory(let path) = row.authSource else { fatalError() }
                let export: [String: Any] = ["captured_at": now, "rate_limits": [
                    "five_hour": ["used_percentage": index * 50 + iteration % 45, "resets_at": now + 18000]
                ]]
                try JSONSerialization.data(withJSONObject: export).write(
                    to: URL(fileURLWithPath: path).appendingPathComponent(ClaudeProbe.usageFileName), options: .atomic)
            }
            if iteration == 0 { engine.start() }
            try await Task.sleep(nanoseconds: iteration == 0 ? 3_000_000_000 : 40_000_000_000)
            let readings = disk.loadCachedSnapshots()
            let history = disk.loadHistory()
            precondition(engine.persistenceError == nil && profiles.loadProfiles() == rows)
            for (index,row) in rows.enumerated() {
                let used = Double(index * 50 + iteration % 45)
                precondition(readings[row.id]?.windows.first?.usedPercent == used)
                precondition(history[row.id]?.last?.primaryUsedPercent == used)
                precondition((history[row.id]?.count ?? 0) <= 144)
            }
            iteration += 1
            print(Date(), "verified", iteration, "elapsed", Int(-start.timeIntervalSinceNow))
            fflush(stdout)
        } while -start.timeIntervalSinceNow < 172800
        print("Complete", iteration, "observations. Inspect timing gaps before certification.")
    }
}
