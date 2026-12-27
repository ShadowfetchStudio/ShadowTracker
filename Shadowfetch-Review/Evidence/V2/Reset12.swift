import Foundation

@testable import ShadowTrackerCore

struct R: ProviderProbe {
  let kind: ProviderKind = .claude
  let json: Data
  func fetchUsage(for p: AccountProfile) async -> UsageSnapshot {
    ClaudeProbe.parseStatusLine(data: json, accountID: p.id)!
  }
}
@main @MainActor struct Reset12 {
  static func main() async throws {
    let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    precondition(base.path.contains("/scratch/shadowtracker-1615/cx-r12."))
    for pin in [true, false] {
      for repeatPoll in [true, false] {
        for variant in ["expired", "lower", "current", "weekly"] {
          let name = "\(variant)-\(pin)-\(repeatPoll)"
          let dir = base.appendingPathComponent(name)
          let now = Int(Date().timeIntervalSince1970)
          let ps = ProfileStore(baseDirectory: dir)
          let p = AccountProfile(
            provider: .claude, label: "Work",
            authSource: .customDirectory(path: dir.appendingPathComponent("Exports").path),
            isPinnedToMenuBar: true)
          try ps.saveProfiles([p])
          var limits = ["seven_day": ["used_percentage": 38, "resets_at": now + 90900]]
          if variant != "weekly" {
            limits["five_hour"] = [
              "used_percentage": variant == "lower" ? 21 : 90,
              "resets_at": variant == "current" ? now + 600 : now - 12,
            ]
          }
          let json = try JSONSerialization.data(
            withJSONObject: ["captured_at": now - 120, "rate_limits": limits] as [String: Any])
          func open() -> UsageMonitorEngine {
            UsageMonitorEngine(
              profileStore: ProfileStore(baseDirectory: dir),
              historyStore: UsageHistoryStore(baseDirectory: dir), probes: [.claude: R(json: json)],
              deleteToken: { _ in fatalError() })
          }
          func show(_ e: UsageMonitorEngine) -> String {
            (e.menuBarSummary.label ?? "-") + " "
              + String(describing: (e.history[p.id] ?? []).map { Int($0.primaryUsedPercent) })
          }
          let a = open()
          a.settings.menuBarStyle = pin ? .iconAndPinned : .iconAndLowest
          var seen = [String]()
          await a.refreshAll()
          seen.append(show(a))
          let expected = variant == "current" ? "10% [90]" : "62% [38]"
          precondition(seen[0] == expected)
          if repeatPoll {
            await a.refreshAll()
            seen.append(show(a))
          }
          a.stop()
          for _ in 1...2 {
            let b = open()
            seen.append(show(b))
            await b.refreshAll()
            seen.append(show(b))
            b.stop()
          }
          print(seen.allSatisfy { $0 == expected } ? "PASS" : "FAIL", name, seen)
        }
      }
    }
  }
}
