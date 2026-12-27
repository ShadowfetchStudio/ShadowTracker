import Foundation

/// Probes Meta Muse Code subscription usage via the documented CLI contract: `muse usage --json` (schemaVersion 1).
public struct MuseProbe: ProviderProbe {
    public let kind: ProviderKind = .muse

    private let timeoutSeconds: TimeInterval
    private let resolveExecutable: @Sendable (String?) -> String?

    public init() {
        self.init(timeoutSeconds: 12) { ProbeUtilities.findExecutable(named: "muse", customPath: $0) }
    }

    init(timeoutSeconds: TimeInterval, resolveExecutable: @escaping @Sendable (String?) -> String?) {
        self.timeoutSeconds = timeoutSeconds
        self.resolveExecutable = resolveExecutable
    }

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        let token: String?
        switch profile.authSource {
        case .webSession:
            token = ProbeCredentials.bearer(await ProbeCredentials.webSession(for: profile)?.accessToken)
        case .manualToken:
            token = ProbeCredentials.manualToken(for: profile)
        case .keychain(let service, let account):
            token = ProbeCredentials.bearer(KeychainHelper.readSecret(service: service, account: account))
        case .autoDetect, .customDirectory, .cliProfile:
            return await fetchCLIUsage(profile: profile)
        case .multiAccountFile:
            // Neither a parent folder nor the default CLI establishes which file entry to use.
            return UsageSnapshot(accountID: profile.id, provider: .muse,
                                 state: .authRequired(message: "Edit Connection and choose a Muse profile folder. Muse CLI can’t select an entry in this file."),
                                 sourceLabel: "Not Connected")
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
        guard let executable = resolveExecutable(executablePath) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .muse,
                state: .error(message: "Muse CLI wasn’t found. Check the executable path in Edit Connection."),
                sourceLabel: "CLI Not Found"
            )
        }

        let process = await ProbeUtilities.processResult(
            executablePath: executable,
            arguments: ["usage", "--json"],
            environmentOverrides: ["MUSE_HOME": home],
            timeoutSeconds: timeoutSeconds
        )
        let output: String
        switch process {
        case .failure(let failure):
            let message: String
            switch failure {
            case .launch: message = "Muse CLI couldn’t start. Check its path and permissions in Edit Connection."
            case .timedOut: message = "Muse CLI timed out. Check your connection and retry."
            case .cancelled: message = "The Muse CLI check was cancelled."
            case .read: message = "Couldn’t read the Muse CLI result. Try refreshing."
            case .outputLimit: message = "Muse CLI returned too much data. Check the CLI version."
            }
            return UsageSnapshot(accountID: profile.id, provider: .muse, state: .error(message: message),
                                 sourceLabel: "Muse CLI")
        case .success(let result):
            guard result.exitCode == 0 else {
                return Self.cliFailure(profile: profile, stdout: result.stdout, stderr: result.stderr)
            }
            output = result.stdout
        }
        guard let snapshot = Self.parseMuseUsageJSON(data: Data(output.utf8), accountID: profile.id) else {
            return UsageSnapshot(
                accountID: profile.id, provider: .muse,
                state: .error(message: "Muse CLI returned no readable usage data. Check the CLI version."),
                sourceLabel: "Muse CLI"
            )
        }
        return UsageRequest.checkingIdentity(snapshot, for: profile)
    }

    /// CLI output can contain secrets. Match explicit failure signals locally and
    /// send only fixed advice to the UI and cache. Exit status alone proves no auth failure.
    private static func cliFailure(profile: AccountProfile, stdout: String, stderr: String) -> UsageSnapshot {
        let text = (stderr.prefix(4096) + "\n" + stdout.prefix(4096)).lowercased()
        func mentions(_ signals: [String]) -> Bool { signals.contains { text.contains($0) } }
        let state: AccountHealthState
        if mentions(["http 429", "rate limited", "too many requests"]) {
            return UsageRequest.rateLimited(profile: profile, source: "Muse CLI", until: Date().addingTimeInterval(120))
        } else if mentions(["offline", "network", "connection refused", "could not resolve", "enotfound",
                            "econnrefused", "econnreset", "enetunreach", "timed out", "timeout"]) {
            state = .error(message: "Muse CLI couldn’t reach Muse. Check your connection and retry.")
        } else if mentions(["not logged in", "not signed in", "unauthorized", "unauthenticated",
                            "http 401", "invalid token", "expired token", "token expired", "authentication required"]) {
            state = .authRequired(message: "Check the selected Muse profile and sign in again.")
        } else {
            state = .error(message: "Muse CLI couldn’t check usage. Retry or check the CLI version and profile folder.")
        }
        return UsageSnapshot(accountID: profile.id, provider: .muse, state: state, sourceLabel: "Muse CLI")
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
               let used = ProbeUtilities.percentage(win["used_percent"]),
               let reset = WindowReset(win["resets_at"], win["resetsAt"], win["resetAt"], win["reset_at"]) {
                windows.append(QuotaWindow(
                    id: "muse-5h",
                    title: "5-Hour Allowance",
                    usedPercent: used,
                    windowDurationSeconds: 18_000,
                    resetsAt: reset.date
                ))
            }
            if let weekly = usage["weekly"] as? [String: Any],
               let used = ProbeUtilities.percentage(weekly["used_percent"]),
               let reset = WindowReset(weekly["resets_at"], weekly["resetsAt"], weekly["resetAt"], weekly["reset_at"]) {
                windows.append(QuotaWindow(
                    id: "muse-weekly",
                    title: "Weekly Pool",
                    usedPercent: used,
                    windowDurationSeconds: 604_800,
                    resetsAt: reset.date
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
                if let reported = dict["usedPercent"] ?? dict["used_percent"] ?? dict["utilization"] {
                    usedPct = ProbeUtilities.percentage(reported)
                } else if let remaining = dict["remainingPercent"] ?? dict["remaining_percent"] {
                    usedPct = ProbeUtilities.percentage(remaining).map { 100 - $0 }
                } else {
                    usedPct = ProbeUtilities.percentage(used: dict["used"], limit: dict["limit"])
                }

                if let usedPct,
                   let reset = WindowReset(dict["resetsAt"], dict["resets_at"], dict["resetAt"], dict["reset_at"]) {
                    let duration = ProbeUtilities.doubleValue(dict["windowSeconds"] ?? dict["window_seconds"]) ?? defaultDuration
                    windows.append(QuotaWindow(
                        id: id,
                        title: title,
                        usedPercent: usedPct,
                        windowDurationSeconds: duration,
                        resetsAt: reset.date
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
