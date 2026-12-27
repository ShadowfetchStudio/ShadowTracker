import Foundation

@testable import ShadowTrackerCore

struct Sim: ProviderProbe {
  let kind: ProviderKind = .claude
  let n: Int
  let epoch: Int
  func fetchUsage(for p: AccountProfile) async -> UsageSnapshot {
    if n == 0 {
      return UsageSnapshot(
        accountID: p.id, provider: kind,
        state: .authRequired(
          message: "No valid usage windows yet. Use Claude Code and refresh after a response."),
        sourceLabel: "Claude Code status line")
    }
    let json: [String: Any] = [
      "captured_at": epoch,
      "rate_limits": ["five_hour": ["used_percentage": n, "resets_at": epoch + 9000]],
    ]
    return ClaudeProbe.parseStatusLine(
      data: try! JSONSerialization.data(withJSONObject: json), accountID: p.id)!
  }
}
@main @MainActor struct Recovery {
  static func main() async throws {
    let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    precondition(base.path.contains("/scratch/shadowtracker-1615/cx-r12."))
    for pin in [true, false] {
      for gap in [false, true] {
        for delta in [-1, 0, 1] {
          let name = "\(pin)-\(gap)-\(delta)"
          let root = base.appendingPathComponent(name)
          let t = (Int(Date().timeIntervalSince1970) - 30) / 1200 * 1200 + 3
          let ps = ProfileStore(baseDirectory: root)
          let p = AccountProfile(
            provider: .claude, label: "Other",
            authSource: .customDirectory(path: root.appendingPathComponent("exports").path),
            isPinnedToMenuBar: true)
          try ps.saveProfiles([p])
          func engine(_ n: Int, _ captured: Int) -> UsageMonitorEngine {
            UsageMonitorEngine(
              profileStore: ProfileStore(baseDirectory: root),
              historyStore: UsageHistoryStore(baseDirectory: root),
              probes: [.claude: Sim(n: n, epoch: captured)], deleteToken: { _ in fatalError() })
          }
          var obs = [String]()
          func show(_ e: UsageMonitorEngine) -> String {
            (e.menuBarSummary.label ?? "-") + " "
              + String(describing: (e.history[p.id] ?? []).map { Int($0.primaryUsedPercent) })
          }
          for (n, when) in [(11, t - 20), (74, t), (0, t), (24, t + delta)] {
            if n == 0 && !gap { continue }
            let e = engine(n, when)
            e.settings.menuBarStyle = pin ? .iconAndPinned : .iconAndLowest
            await e.refreshAll()
            obs.append(show(e))
            e.stop()
          }
          for _ in 1...2 {
            let next = engine(24, t + delta)
            obs.append(show(next))
            next.stop()
          }
          let prior = delta > 0 ? "76% [11, 24]" : (gap ? "- [11, 74]" : "26% [11, 74]")
          precondition(obs.suffix(3).allSatisfy { $0 == prior })
          for (u, age) in [(0, 0), (17, -1), (0, 0), (5, 0), (94, 10)] {
            let more = engine(u, t + age)
            await more.refreshAll()
            let expected = u == 94 ? "6% [11, 94]" : (delta > 0 ? "- [11, 24]" : "- [11, 74]")
            precondition(show(more) == expected)
            more.stop()
            for _ in 1...2 {
              let again = engine(u, t + age)
              precondition(show(again) == expected)
              again.stop()
            }
          }
          print("PASS", name)
        }
      }
    }
  }
}
