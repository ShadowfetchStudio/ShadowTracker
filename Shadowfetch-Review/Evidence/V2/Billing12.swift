import Darwin
import Foundation

@testable import ShadowTrackerCore

struct Billing: ProviderProbe {
  let kind: ProviderKind = .muse
  let used: Int
  let web: Bool
  func fetchUsage(for p: AccountProfile) async -> UsageSnapshot {
    let reset = Int(Date().timeIntervalSince1970) + 6000
    let date = Date().addingTimeInterval(used == 12 ? -1510 : (used == 74 ? -65 : -5))
    let window: [String: Any] = ["used_percent": used, "resets_at": reset, "resetsAt": reset]
    let address = "work@example.invalid"
    if web {
      let obj: [String: Any] = [
        "user_email": address, "subs_tier_name": "Power", "is_subs_active": used != 0,
        "subs_usage": ["window": window],
      ]
      return MuseProbe.parseMuseKeyResponse(
        data: try! JSONSerialization.data(withJSONObject: obj), accountID: p.id, now: date)!
    }
    let obj: [String: Any] = ["email": address, "tier": "Power", "fiveHour": window]
    return MuseProbe.parseMuseUsageJSON(
      data: try! JSONSerialization.data(withJSONObject: obj), accountID: p.id, now: date)!
  }
}
@main @MainActor struct Billing12 {
  static func main() async throws {
    let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    precondition(base.path.contains("/scratch/shadowtracker-1615/cx-r12."))
    let stage = CommandLine.arguments[1]
    let name = CommandLine.arguments[2]
    let root = base.appendingPathComponent(name)
    let store = ProfileStore(baseDirectory: root)
    let web = name.hasPrefix("web")
    if stage == "seed" {
      let source: AuthSource =
        web
        ? .webSession(keychainAccount: "websession-muse-" + UUID().uuidString)
        : .customDirectory(path: root.appendingPathComponent("Synthetic").path)
      let profile = AccountProfile(
        provider: .muse, label: "Work", accountIdentifier: "work@example.invalid",
        authSource: source, isPinnedToMenuBar: true)
      try store.saveProfiles([profile])
    }
    let profile = try store.readProfiles()[0]
    let used = stage == "seed" ? 12 : (stage == "repair" ? 86 : (stage == "inactive" ? 0 : 74))
    let history: UsageHistoryStore
    if stage == "crash" {
      history = UsageHistoryStore(baseDirectory: root, didSaveHistory: { _exit(27) })
    } else {
      history = UsageHistoryStore(baseDirectory: root)
    }
    let app = UsageMonitorEngine(
      profileStore: store, historyStore: history, probes: [.muse: Billing(used: used, web: web)],
      deleteToken: { _ in fatalError() })
    if stage != "read" { await app.refreshAll() }
    let s = app.snapshots[profile.id]!
    let note: String
    if case .localOnly = s.state {
      note = s.localUsageMessage
    } else {
      note = s.state.statusMessage ?? "ok"
    }
    print(
      name, stage, app.menuBarSummary.label ?? "-", s.state, note,
      (app.history[profile.id] ?? []).map { Int($0.primaryUsedPercent) })
    if stage == "seed" { precondition(app.menuBarSummary.label == "88%") }
    if stage == "crash" { fatalError("expected termination after saving history") }
    if stage == "repair" { precondition(app.menuBarSummary.label == "14%") }
    app.stop()
  }
}
