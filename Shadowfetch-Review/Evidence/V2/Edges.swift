import Foundation

@testable import ShadowTrackerCore

@main @MainActor struct Edges {
  static func main() async throws {
    var checks = 0
    var failures = 0
    let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    precondition(base.path.contains("/scratch/shadowtracker-1615/engine13."))
    for pinned in [false, true] {
      for reversed in [false, true] {
        for action in [
          "first-expired", "first-expired-without-cache", "became-expired", "reset-moved", "unrelated-expired",
          "expired-all", "earlier-still-live", "earlier-expired-same", "tied-conflict",
          "genuine-later", "exact-same", "earlier-identical", "no-window",
        ] {
          let id = UUID()
          let root = base.appendingPathComponent(id.uuidString)
          let profile = AccountProfile(
            id: id, provider: .claude, label: "Local",
            authSource: .customDirectory(path: root.path), isPinnedToMenuBar: true)
          let store = ProfileStore(baseDirectory: root)
          let disk = UsageHistoryStore(baseDirectory: root)
          try store.saveProfiles([profile])
          let now = Int(Date().timeIntervalSince1970)
          let captured = now - 120
          let fast = reversed ? "seven_day" : "five_hour"
          let slow = reversed ? "five_hour" : "seven_day"
          func emit(_ t: Int, _ high: Int?, _ highReset: Int, _ low: Int?, _ lowReset: Int) throws {
            var limits = [String: [String: Int]]()
            if let high { limits[fast] = ["used_percentage": high, "resets_at": highReset] }
            if let low { limits[slow] = ["used_percentage": low, "resets_at": lowReset] }
            let data: [String: Any] = ["captured_at": t, "rate_limits": limits]
            try JSONSerialization.data(withJSONObject: data).write(
              to: root.appendingPathComponent(ClaudeProbe.usageFileName))
          }
          func open() -> UsageMonitorEngine {
            UsageMonitorEngine(
              profileStore: store, historyStore: disk, probes: [.claude: ClaudeProbe()],
              deleteToken: { _ in fatalError() })
          }
          let firstExpired = action.hasPrefix("first-expired")
          let naturalReset = now + 3
          let startReset = action == "became-expired" ? naturalReset : now + 600
          try emit(captured, 91, firstExpired ? now - 60 : startReset, 24, now + 86400)
          let a = open()
          a.settings.menuBarStyle = pinned ? .iconAndPinned : .iconAndLowest
          await a.refreshAll()
          a.stop()
          var expected = firstExpired ? "76%" : "-"
          var last: Double = firstExpired ? 24 : 91
          if action != "first-expired" {
            try FileManager.default.removeItem(
              at: root.appendingPathComponent("snapshot_cache.json"))
          }
          switch action {
          case "became-expired":
            // Observe an actual clock crossing with identical file bytes.
            precondition(a.menuBarSummary.label == "9%")
            while Date().timeIntervalSince1970 <= Double(naturalReset) {
              try await Task.sleep(nanoseconds: 50_000_000)
            }
            expected = "76%"
          case "reset-moved":
            try emit(captured, 91, now - 60, 24, now + 86400)
          case "unrelated-expired": try emit(captured, 90, now - 60, 24, now + 86400)
          case "expired-all": try emit(captured, 91, now - 60, 24, now - 30)
          case "earlier-still-live": try emit(captured - 1, 11, now + 600, nil, 0)
          case "earlier-expired-same": try emit(captured - 1, 91, now - 60, 24, now + 86400)
          case "tied-conflict": try emit(captured, 11, now + 600, nil, 0)
          case "genuine-later":
            try emit(captured + 1, 11, now + 600, nil, 0)
            expected = "89%"
            last = 11
          case "exact-same": expected = "9%"
          case "earlier-identical": try emit(captured - 1, 91, now + 600, 24, now + 86400)
          case "no-window": try emit(captured, nil, 0, nil, 0)
          default: break
          }
          var seen = [String]()
          func check(_ engine: UsageMonitorEngine) {
            checks += 1
            let label = engine.menuBarSummary.label ?? "-"
            let used = engine.history[id]?.last?.primaryUsedPercent ?? -1
            seen.append(label + "|" + String(used))
            if label != expected || used != last {
              failures += 1
              print("FAIL", action, pinned, reversed, label, used, expected, last)
            }
          }
          let b = open()
          await b.refreshAll()
          check(b)
          b.stop()
          for _ in 0..<2 {
            let e = open()
            check(e)
            await e.refreshAll()
            check(e)
            e.stop()
          }
          print("CASE", action, pinned, reversed, seen)
        }
      }
    }
    print("52 cases", checks, "observations", failures, "failed")
  }
}
