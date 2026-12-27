import AppKit
import SwiftUI

@testable import ShadowTrackerCore

@main @MainActor struct Hosted {
  static func main() async throws {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.prohibited)
    NSApp.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
    let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    precondition(root.path.contains("/scratch/shadowtracker-1615/engine13."))
    var failures = 0
    var checks = 0
    for name in ["web", "cli", "web-inactive", "web-control", "cli-control", "claude"] {
      let dir = root.appendingPathComponent(name)
      let saved = ProfileStore(baseDirectory: dir)
      if name == "claude" {
        try saved.saveProfiles([
          AccountProfile(
            provider: .claude, label: "PrivateName", authSource: .customDirectory(path: dir.path))
        ])
      }
      let e = UsageMonitorEngine(
        profileStore: saved, historyStore: UsageHistoryStore(baseDirectory: dir),
        probes: [.claude: ClaudeProbe()], deleteToken: { _ in fatalError() })
      if name == "claude" { await e.refreshAll() }
      for privacy in [false, true] {
        e.settings.privateDashboard = privacy
        for dark in [false, true] {
          let panel = Host(
            PopoverDashboardView(
              engine: e, onOpenSettings: { fatalError() }, onAddAccount: { fatalError() },
              onEditAccount: { _ in fatalError() }, onSignInAccount: { _ in fatalError() },
              onQuit: { fatalError() }), dark: dark)
          let text = panel.text
          let ok: Bool
          switch name {
          case "claude":
            ok =
              text.contains("Check the Claude Code helper and folder.")
              && text.contains("Edit Connection") && !text.contains("Sign-in required")
              && (!privacy || !text.contains("PrivateName"))
          case "web-inactive": ok = text.contains("no active Muse Code subscription")
          case "web", "cli":
            ok =
              !text.contains("subscription") && text.contains("Retry")
              && text.contains(privacy ? "Couldn’t refresh." : "Usage readings disagree.")
          default:
            ok =
              !text.contains("subscription") && !text.contains("Usage readings disagree.")
              && e.menuBarSummary.label == "26%"
          }
          print(
            ok ? "PASS" : "FAIL", name, "private", privacy, "dark", dark,
            panel.nodes.filter {
              $0.summary.contains("Check the Claude") || $0.summary.contains("failed")
                || $0.summary.contains("Retry") || $0.summary.contains("disagree")
                || $0.summary.contains("subscription") || $0.summary.contains("Couldn’t refresh")
            }.map(\.summary))
          if !ok {
            failures += 1
            print(text)
          }
          checks += 1
          panel.window.close()
        }
      }
      e.stop()
    }
    precondition(!NSApp.windows.contains(where: \.isVisible))
    print(checks, "offscreen checks,", failures, "failures")
  }
}
