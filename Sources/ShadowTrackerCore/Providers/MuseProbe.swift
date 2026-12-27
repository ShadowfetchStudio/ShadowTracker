import Foundation

/// Probes Meta Muse Code subscription usage via the documented CLI contract: `muse usage --json` (schemaVersion 1).
public struct MuseProbe: ProviderProbe {
    public let kind: ProviderKind = .muse

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        let token: String?
        switch profile.authSource {
        case .webSession:
            token = ProbeCredentials.bearer(await ProbeCredentials.webSession(for: profile)?.accessToken)
        case .manualToken:
            token = ProbeCredentials.manualToken(for: profile)
        case .keychain(let service, let account):
            token = ProbeCredentials.bearer(KeychainHelper.readSecret(service: service, account: account))
        case .autoDetect, .customDirectory, .cliProfile, .multiAccountFile:
            return await fetchCLIUsage(profile: profile)
        }
        guard let token else {
            return UsageSnapshot(
                accountID: profile.id, provider: .muse,
                state: .authRequired(message: "Sign in to Muse or update this account’s token."),
                sourceLabel: "Not Connected"
            )
        }
        return await fetchMuseHTTPUsage(profile: profile, accessToken: token)
    }

    private func fetchCLIUsage(profile: AccountProfile) async -> UsageSnapshot {
        var executablePath: String?
        var home = ProviderKind.muse.defaultConfigDirectory
        switch profile.authSource {
        case .customDirectory(let path):
            home = ProbeUtilities.expandPath(path)
        case .multiAccountFile(let path, _):
            guard !path.isEmpty else {
                return UsageSnapshot(accountID: profile.id, provider: .muse,
                                     state: .authRequired(message: "Choose a Muse profile folder."), sourceLabel: "Muse CLI")
            }
            home = URL(fileURLWithPath: ProbeUtilities.expandPath(path)).deletingLastPathComponent().path
        case .cliProfile(let executable, let env):
            executablePath = executable
            if let configured = env["MUSE_HOME"] { home = ProbeUtilities.expandPath(configured) }
        default: break
        }
        guard home.hasPrefix("/") else {
            return UsageSnapshot(
                accountID: profile.id, provider: .muse,
                state: .authRequired(message: "Choose a valid Muse profile folder."), sourceLabel: "Muse CLI"
            )
        }
        guard let executable = ProbeUtilities.findExecutable(named: "muse", customPath: executablePath) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .authRequired(message: "Check the Muse CLI path or sign in with your browser."),
                sourceLabel: "CLI Not Found"
            )
        }

        guard let result = await ProbeUtilities.runProcess(
            executablePath: executable,
            arguments: ["usage", "--json"],
            environmentOverrides: ["MUSE_HOME": home],
            timeoutSeconds: 12
        ) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .error(message: "Muse CLI didn’t complete. Check the executable or refresh again."),
                sourceLabel: "Muse CLI"
            )
        }

        guard result.exitCode == 0 else {
            // CLI diagnostics can include sensitive headers or local file paths.
            return UsageSnapshot(
                accountID: profile.id, provider: .muse,
                state: .authRequired(message: "Check the selected Muse profile and sign in again."),
                sourceLabel: "Muse CLI"
            )
        }
        guard let snapshot = Self.parseMuseUsageJSON(data: Data(result.stdout.utf8), accountID: profile.id) else {
            return UsageSnapshot(
                accountID: profile.id, provider: .muse,
                state: .error(message: "Muse CLI returned no readable usage data. Check the CLI version."),
                sourceLabel: "Muse CLI"
            )
        }
        if case .multiAccountFile(_, let key) = profile.authSource,
           !ProbeCredentials.matches(key, identifiers: snapshot.accountEmail) {
            return UsageSnapshot(accountID: profile.id, provider: .muse,
                                 state: .authRequired(message: "Choose a matching Muse profile folder."), sourceLabel: "Muse CLI")
        }
        return UsageRequest.checkingIdentity(snapshot, for: profile)
    }

    private func fetchMuseHTTPUsage(profile: AccountProfile, accessToken: String) async -> UsageSnapshot {
        let url = URL(string: "https://api.meta.ai/muse-code/key")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("1.0.0", forHTTPHeaderField: "x-api-version")
        req.httpBody = Data(#"{"onboard":false}"#.utf8)

        return await UsageRequest.fetch(req, profile: profile, source: "Muse OAuth") { data in
            Self.parseMuseKeyResponse(data: data, accountID: profile.id)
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
        guard !isSubscribed || !windows.isEmpty else { return nil }
        return UsageSnapshot(
            accountID: accountID,
            provider: .muse,
            planName: plan,
            accountEmail: (email?.isEmpty == false) ? email : nil,
            windows: isSubscribed ? windows : [],
            state: isSubscribed ? .ok : .localOnly(reason: "Signed in, no active Muse Code subscription."),
            fetchedAt: now,
            sourceLabel: "Muse OAuth"
        )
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

        guard !windows.isEmpty else { return nil }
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
