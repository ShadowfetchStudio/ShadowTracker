import Foundation
import ShadowTrackerCore
let root = URL(fileURLWithPath: CommandLine.arguments[1],isDirectory:true).standardizedFileURL.path
let expected = root + "/Library/Application Support/ShadowTracker"
let paths = [ProfileStore().baseDirectory.path, UsageHistoryStore().baseDirectory.path]
guard paths.allSatisfy({ $0 == expected }) else { print("Application Support did not resolve to the disposable root. Skip launch.");exit(71) }
guard NSHomeDirectory() == root else { print("Home isolation failed. Skip launch.");exit(72) }
print("Both default stores and home resolve to the disposable root")
if CommandLine.arguments.contains("--empty") {
    precondition(!FileManager.default.fileExists(atPath: expected))
    print("Verified absent app support folder")
    exit(0)
}
try ProfileStore().saveProfiles([AccountProfile(provider: .codex, label:"Paused QA fixture",isEnabled:false)])
try ProfileStore().saveSettings(AppSettings())
