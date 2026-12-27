import Darwin
import Foundation

/// Reads an opt-in quota export from Claude Code's status line. Polling never
/// opens a credential file, reads a Keychain item or contacts a Claude service.
public struct ClaudeProbe: ProviderProbe {
    public let kind: ProviderKind = .claude
    public static let usageFileName = "shadowtracker-usage.json"
    private static let source = "Claude Code status line"

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        func unavailable(_ message: String) -> UsageSnapshot {
            UsageSnapshot(accountID: profile.id, provider: .claude,
                          state: .authRequired(message: message), sourceLabel: Self.source)
        }
        let directory: String
        switch profile.authSource {
        case .autoDetect:
            directory = kind.defaultConfigDirectory
        case .customDirectory(let path):
            directory = ProbeUtilities.expandPath(path)
        default:
            return unavailable("Edit this account and choose a Claude Code status line folder. Older sign-ins are no longer used.")
        }

        guard !Task.isCancelled, directory.hasPrefix("/"),
              let data = Self.readExport(in: directory) else {
            return unavailable("Set up the Claude Code status line helper, then use Claude Code and refresh. Check the folder in Edit Account.")
        }
        guard let snapshot = Self.parseStatusLine(data: data, accountID: profile.id) else {
            return unavailable("No valid usage windows yet. Use Claude Code and refresh after a response.")
        }
        return snapshot
    }

    /// The helper emits a small regular file. Never follow a link into a different file,
    /// block on a named pipe, or load arbitrary session data from the selected folder.
    private static func readExport(in directory: String) -> Data? {
        let path = URL(fileURLWithPath: directory).appendingPathComponent(usageFileName).path
        let fd = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? handle.close() }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              info.st_size > 0, info.st_size <= 4096,
              let data = try? handle.read(upToCount: 4097), data.count == info.st_size else { return nil }
        return data
    }

    public static func parseStatusLine(
        data: Data, accountID: UUID, now: Date = Date()
    ) -> UsageSnapshot? {
        func number(_ value: Any?) -> Double? {
            guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
                  n.doubleValue.isFinite else { return nil }
            return n.doubleValue
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let captured = number(root["captured_at"]), captured > 0, captured <= now.timeIntervalSince1970,
              let limits = root["rate_limits"] as? [String: Any] else { return nil }

        var windows: [QuotaWindow] = []
        func append(_ key: String, id: String, title: String, seconds: TimeInterval) {
            guard let entry = limits[key] as? [String: Any],
                  let used = number(entry["used_percentage"]), (0...100).contains(used),
                  let reset = number(entry["resets_at"]), reset > captured, reset <= 253_402_300_799 else { return }
            windows.append(QuotaWindow(id: id, title: title, usedPercent: used, windowDurationSeconds: seconds,
                                       resetsAt: Date(timeIntervalSince1970: reset)))
        }
        append("five_hour", id: "claude-5h", title: "5-Hour Session", seconds: 18_000)
        append("seven_day", id: "claude-7d", title: "7-Day Weekly", seconds: 604_800)
        guard !windows.isEmpty else { return nil }

        // Re-reading the export is not a new observation. Retain its original age.
        var snapshot = UsageSnapshot(accountID: accountID, provider: .claude, windows: windows,
                                     fetchedAt: Date(timeIntervalSince1970: captured), sourceLabel: source)
        if snapshot.currentWindow(now: now) == nil {
            snapshot.state = .localOnly(reason: "Waiting for newer usage. Send a message in Claude Code and refresh after its response.")
        }
        return snapshot
    }

    /// Retained for clients parsing previously exported fixtures. Never called by the live probe.
    public static func parseOAuthUsageResponse(
        data: Data,
        accountID: UUID,
        fallbackPlan: String? = nil,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        var windows: [QuotaWindow] = []

        func appendWindow(key: String, id: String, title: String, duration: TimeInterval) {
            guard let dict = json[key] as? [String: Any],
                  let utilization = ProbeUtilities.percentage(dict["utilization"]) else {
                return
            }
            let resetsAt = ProbeUtilities.parseISO8601(dict["resets_at"] as? String)
            windows.append(QuotaWindow(
                id: id,
                title: title,
                usedPercent: utilization,
                windowDurationSeconds: duration,
                resetsAt: resetsAt
            ))
        }

        appendWindow(key: "five_hour", id: "claude-5h", title: "5-Hour Session", duration: 18_000)
        appendWindow(key: "seven_day", id: "claude-7d", title: "7-Day Weekly", duration: 604_800)
        appendWindow(key: "seven_day_sonnet", id: "claude-sonnet", title: "Weekly · Sonnet", duration: 604_800)
        appendWindow(key: "seven_day_opus", id: "claude-opus", title: "Weekly · Opus", duration: 604_800)

        var creditsInfo: CreditsInfo?
        if let extra = json["extra_usage"] as? [String: Any], (extra["is_enabled"] as? Bool) == true {
            let usedCents = ProbeUtilities.doubleValue(extra["used_credits"])
            let limitCents = ProbeUtilities.doubleValue(extra["monthly_limit"])
            let usedUSD = usedCents.flatMap { $0 >= 0 ? $0 / 100.0 : nil }
            let limitUSD = limitCents.flatMap { $0 >= 0 ? $0 / 100.0 : nil }
            creditsInfo = CreditsInfo(
                usedUSD: usedUSD,
                limitUSD: limitUSD,
                remainingUSD: (usedUSD != nil && limitUSD != nil) ? max(0, limitUSD! - usedUSD!) : nil,
                note: "Extra Usage enabled"
            )
        }

        guard !windows.isEmpty || creditsInfo != nil else { return nil }
        return UsageSnapshot(
            accountID: accountID,
            provider: .claude,
            planName: fallbackPlan,
            windows: windows,
            credits: creditsInfo,
            state: .ok,
            fetchedAt: now,
            sourceLabel: "Claude OAuth"
        )
    }
}
