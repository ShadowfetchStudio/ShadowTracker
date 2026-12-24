import Foundation

/// Probes Meta Muse Code subscription usage via the documented CLI contract: `muse usage --json` (schemaVersion 1).
public struct MuseProbe: ProviderProbe {
    public let kind: ProviderKind = .muse

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        if case .webSession(let key) = profile.authSource {
            if let payload = WebSessionPayload.load(keychainAccount: key),
               (payload.cookieHeader?.isEmpty == false || payload.accessToken?.isEmpty == false) {
                return UsageSnapshot(
                    accountID: profile.id,
                    provider: .muse,
                    planName: payload.planName ?? "Muse Code",
                    accountEmail: payload.email ?? profile.accountIdentifier,
                    windows: [],
                    state: .localOnly(reason: "Signed in via web. Install `muse` CLI for live 5h/weekly meters."),
                    sourceLabel: "Muse Web"
                )
            }
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .authRequired(message: "Muse session expired. Click Sign In to verify."),
                sourceLabel: "Not Connected"
            )
        }

        let (executablePath, env) = resolveCLIInvocation(for: profile)
        guard let executable = ProbeUtilities.findExecutable(named: "muse", customPath: executablePath) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .authRequired(message: "Install the `muse` CLI or configure its binary path in Account Settings."),
                sourceLabel: "CLI Not Found"
            )
        }

        guard let result = await ProbeUtilities.runProcess(
            executablePath: executable,
            arguments: ["usage", "--json"],
            environmentOverrides: env,
            timeoutSeconds: 12
        ) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .error(message: "`muse usage --json` timed out."),
                sourceLabel: "Muse CLI"
            )
        }

        guard result.exitCode == 0, let data = result.stdout.data(using: .utf8),
              let snapshot = Self.parseMuseUsageJSON(data: data, accountID: profile.id) else {
            let errHint = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .authRequired(message: errHint.isEmpty ? "Sign in via `muse login` to view Muse quotas." : errHint),
                sourceLabel: "Muse CLI"
            )
        }

        return snapshot
    }

    private func resolveCLIInvocation(for profile: AccountProfile) -> (executable: String?, env: [String: String]) {
        switch profile.authSource {
        case .autoDetect:
            return (nil, [:])
        case .customDirectory(let path):
            return (nil, ["MUSE_HOME": path])
        case .cliProfile(let executable, let env):
            return (executable, env)
        case .multiAccountFile(let path, _):
            let dir = URL(fileURLWithPath: ProbeUtilities.expandPath(path)).deletingLastPathComponent().path
            return (nil, ["MUSE_HOME": dir])
        case .keychain, .manualToken, .webSession:
            return (nil, [:])
        }
    }

    /// Pure parser for `muse usage --json` (schemaVersion 1) exposed for unit testing.
    public static func parseMuseUsageJSON(
        data: Data,
        accountID: UUID,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        var windows: [QuotaWindow] = []

        func extractWindow(
            keys: [String],
            id: String,
            title: String,
            defaultDuration: TimeInterval
        ) {
            for key in keys {
                guard let dict = json[key] as? [String: Any] else { continue }
                let usedPct: Double?
                if let pct = ProbeUtilities.doubleValue(dict["usedPercent"] ?? dict["used_percent"] ?? dict["utilization"]) {
                    usedPct = pct
                } else if let rem = ProbeUtilities.doubleValue(dict["remainingPercent"] ?? dict["remaining_percent"]) {
                    usedPct = 100.0 - rem
                } else if let used = ProbeUtilities.doubleValue(dict["used"]),
                          let limit = ProbeUtilities.doubleValue(dict["limit"]), limit > 0 {
                    usedPct = (used / limit) * 100.0
                } else {
                    usedPct = nil
                }

                if let usedPct {
                    let resetAt = ProbeUtilities.parseEpochOrISO(dict["resetsAt"] ?? dict["resets_at"] ?? dict["resetAt"])
                    let duration = ProbeUtilities.doubleValue(dict["windowSeconds"] ?? dict["window_seconds"]) ?? defaultDuration
                    windows.append(QuotaWindow(
                        id: id,
                        title: title,
                        usedPercent: usedPct,
                        windowDurationSeconds: duration,
                        resetsAt: resetAt
                    ))
                    return
                }
            }
        }

        extractWindow(
            keys: ["fiveHour", "five_hour", "sessionWindow", "session"],
            id: "muse-5h",
            title: "5-Hour Allowance",
            defaultDuration: 18_000
        )
        extractWindow(
            keys: ["weekly", "weeklyAllowance", "weekly_allowance", "seven_day"],
            id: "muse-weekly",
            title: "Weekly Pool",
            defaultDuration: 604_800
        )

        let tier = (json["tier"] as? String) ?? (json["plan"] as? String) ?? "Muse Code"
        let contributorMode = json["contributorMode"] as? Bool ?? json["contributor_mode"] as? Bool
        let credits = contributorMode.map { mode in
            CreditsInfo(note: mode ? "Contributor Mode: On" : "Contributor Mode: Off")
        }

        return UsageSnapshot(
            accountID: accountID,
            provider: .muse,
            planName: tier,
            accountEmail: json["email"] as? String,
            windows: windows,
            credits: credits,
            state: .ok,
            fetchedAt: now,
            sourceLabel: "Muse CLI"
        )
    }
}
