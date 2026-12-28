import AppKit
import Foundation
@testable import ShadowTrackerCore

let scratch = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true).standardizedFileURL
let app = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true).standardizedFileURL
let executable = app.appendingPathComponent("Contents/MacOS/ShadowTracker")
let dataDir = scratch.appendingPathComponent("home/Library/Application Support/ShadowTracker")
let profiles = ProfileStore(baseDirectory: dataDir)
let original = profiles.loadProfiles()
let empty = CommandLine.arguments.contains("--empty")
precondition(empty ? original.isEmpty : original.count == 1 && original[0].label == "Paused QA fixture" && !original[0].isEnabled)
let upgrade = CommandLine.arguments.contains("--upgrade")
for index in 1...((empty || upgrade) ? 1 : 3) {
    let child = Process()
    child.executableURL = executable
    child.currentDirectoryURL = scratch
    let home = scratch.appendingPathComponent("home").path
    child.environment = ["HOME":home, "CFFIXED_USER_HOME":home, "TMPDIR":scratch.appendingPathComponent("tmp").path,
                         "PATH":"/usr/bin:/bin"]
    child.standardInput = FileHandle.nullDevice
    child.standardOutput = FileHandle.nullDevice
    child.standardError = FileHandle.nullDevice
    let start = ProcessInfo.processInfo.systemUptime
    try child.run()
    let pid = child.processIdentifier
    var ready: Double?
    var graceful = false
    while child.isRunning && ProcessInfo.processInfo.systemUptime - start < 5 {
        if let run = NSRunningApplication(processIdentifier: pid), run.isFinishedLaunching,
           run.bundleIdentifier == "com.shadowfetch.shadowtracker", run.processIdentifier == pid {
            ready = ProcessInfo.processInfo.systemUptime - start
            break
        }
        RunLoop.current.run(until: Date().addingTimeInterval(0.01))
    }
    if ready != nil {
        RunLoop.current.run(until: Date().addingTimeInterval(2))
    }
    if child.isRunning, let run = NSRunningApplication(processIdentifier: pid), run.processIdentifier == pid {
        graceful = run.terminate()
        let limit = Date().addingTimeInterval(3)
        while child.isRunning && Date() < limit { RunLoop.current.run(until: Date().addingTimeInterval(0.02)) }
    }
    if child.isRunning { graceful = false; child.terminate() }
    child.waitUntilExit()
    let unchanged = profiles.loadProfiles() == original
    let clean = !FileManager.default.fileExists(atPath: dataDir.appendingPathComponent("snapshot_cache.json").path)
             && !FileManager.default.fileExists(atPath: dataDir.appendingPathComponent("history_48h.json").path)
    print("run", index, "ready ms", (ready ?? -1) * 1000, "graceful", graceful, "exit", child.terminationStatus,
          "unchanged profiles", unchanged, "no usage files", clean)
    guard ready != nil, graceful, child.terminationStatus == 0, unchanged else { exit(1) }
    if upgrade {
        // 1.3 writes an empty snapshot array even with every profile paused.
        let disk = UsageHistoryStore(baseDirectory: dataDir)
        guard try disk.readCachedSnapshots(repair: false).isEmpty, try disk.readHistory(repair: false).isEmpty else { exit(1) }
    } else if !clean { exit(1) }
}
