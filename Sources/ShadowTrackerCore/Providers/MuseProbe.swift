import Foundation

/// Probes Meta Muse Code subscription usage via the documented CLI contract: `muse usage --json` (schemaVersion 1).
public struct MuseProbe: ProviderProbe {
    public let kind: ProviderKind = .muse

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        if case .webSession(let key) = profile.authSource {
            guard let payload = WebSessionPayload.load(keychainAccount: key),
                  let token = payload.accessToken, !token.isEmpty else {
                return UsageSnapshot(
                    accountID: profile.id,
                    provider: .muse,
                    state: .authRequired(message: "Click Sign In to authenticate Muse via Meta device OAuth."),
                    sourceLabel: "Not Connected"
                )
            }
            if let snapshot = await fetchMuseHTTPUsage(profile: profile, accessToken: token) {
                return snapshot
            }
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                accountEmail: payload.email ?? profile.accountIdentifier,
                state: .error(message: "Could not read Muse quota from api.meta.ai. Try signing in again."),
                sourceLabel: "Muse OAuth"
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

    private func fetchMuseHTTPUsage(profile: AccountProfile, accessToken: String) async -> UsageSnapshot? {
        guard let url = URL(string: "https://api.meta.ai/muse-code/key") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("1.0.0", forHTTPHeaderField: "x-api-version")
        req.httpBody = Data(#"{"onboard":false}"#.utf8)

        do {
            let (data, resp) = try await ProbeUtilities.session.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return Self.parseMuseKeyResponse(data: data, accountID: profile.id)
        } catch {
            return nil
        }
    }

    /// Pure parser for `POST https://api.meta.ai/muse-code/key` exposed for unit testing.
    public static func parseMuseKeyResponse(
        data: Data,
        accountID: UUID,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let email = (json["user_email"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let plan = (json["subs_tier_name"] as? String) ?? "Muse Code"
        var windows: [QuotaWindow] = []

        if let usage = json["subs_usage"] as? [String: Any] {
            if let win = usage["window"] as? [String: Any],
               let used = ProbeUtilities.doubleValue(win["used_percent"]) {
                windows.append(QuotaWindow(
                    id: "muse-5h",
                    title: "5-Hour Allowance",
                    usedPercent: used,
                    windowDurationSeconds: 18_000,
                    resetsAt: ProbeUtilities.parseEpochOrISO(win["resets_at"])
                ))
            }
            if let weekly = usage["weekly"] as? [String: Any],
               let used = ProbeUtilities.doubleValue(weekly["used_percent"]) {
                windows.append(QuotaWindow(
                    id: "muse-weekly",
                    title: "Weekly Pool",
                    usedPercent: used,
                    windowDurationSeconds: 604_800,
                    resetsAt: ProbeUtilities.parseEpochOrISO(weekly["resets_at"])
                ))
            }
        }

        let isSubscribed = (json["is_subs_active"] as? Bool) ?? true
        return UsageSnapshot(
            accountID: accountID,
            provider: .muse,
            planName: plan,
            accountEmail: (email?.isEmpty == false) ? email : nil,
            windows: windows,
            state: isSubscribed ? .ok : .localOnly(reason: "Signed in, no active Muse Code subscription."),
            fetchedAt: now,
            sourceLabel: "Muse OAuth"
        )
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
