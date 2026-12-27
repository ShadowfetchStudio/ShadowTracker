import Foundation

/// Probes OpenAI Codex / ChatGPT subscription usage via `wham/usage`. Local session counts cannot estimate quota percentages.
public struct CodexProbe: ProviderProbe {
    public let kind: ProviderKind = .codex

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        guard let creds = await resolveCredentials(for: profile) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .codex,
                state: .authRequired(message: "Click Sign In to authenticate your Codex account via your browser."),
                sourceLabel: "Not Connected"
            )
        }

        return await fetchRemoteWhamUsage(profile: profile, creds: creds)
    }

    // MARK: - Credentials

    private struct ResolvedCredentials {
        let accessToken: String
        let accountId: String?
        let email: String?
    }

    private func resolveCredentials(for profile: AccountProfile) async -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            return loadAuthJSON(inDirectory: ProviderKind.codex.defaultConfigDirectory)
        case .customDirectory(let path):
            return loadAuthJSON(inDirectory: ProbeUtilities.expandPath(path))
        case .cliProfile(_, let env):
            let dir = env["CODEX_HOME"].map(ProbeUtilities.expandPath) ?? ProviderKind.codex.defaultConfigDirectory
            return loadAuthJSON(inDirectory: dir)
        case .manualToken:
            guard let token = ProbeCredentials.manualToken(for: profile) else { return nil }
            return ResolvedCredentials(accessToken: token, accountId: nil, email: extractEmail(fromToken: token))
        case .webSession:
            guard let payload = await ProbeCredentials.webSession(for: profile),
                  let token = ProbeCredentials.bearer(payload.accessToken) else { return nil }
            return ResolvedCredentials(
                accessToken: token,
                accountId: payload.organizationID,
                email: payload.email ?? extractEmail(fromToken: token)
            )
        case .keychain(let service, let account):
            guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
            if let data = raw.data(using: .utf8), let parsed = parseAuthData(data) {
                return parsed
            }
            guard let token = ProbeCredentials.bearer(raw) else { return nil }
            return ResolvedCredentials(accessToken: token, accountId: nil, email: extractEmail(fromToken: token))
        case .multiAccountFile(let path, let key):
            let url = URL(fileURLWithPath: ProbeUtilities.expandPath(path))
            guard let data = try? Data(contentsOf: url), let creds = parseAuthData(data),
                  ProbeCredentials.matches(key, identifiers: creds.accountId, creds.email) else { return nil }
            return creds
        }
    }

    private func loadAuthJSON(inDirectory directory: String) -> ResolvedCredentials? {
        let url = URL(fileURLWithPath: directory).appendingPathComponent("auth.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parseAuthData(data)
    }

    private func parseAuthData(_ data: Data) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let tokens = root["tokens"] as? [String: Any] ?? root
        guard let accessToken = ProbeCredentials.bearer(tokens["access_token"] as? String) else {
            return nil
        }
        let accountId = (tokens["account_id"] as? String) ?? (root["account_id"] as? String)
        let idToken = (tokens["id_token"] as? String) ?? (root["id_token"] as? String)
        let email = extractEmail(fromToken: idToken ?? accessToken) ?? (tokens["email"] as? String)
        return ResolvedCredentials(accessToken: accessToken, accountId: accountId, email: email)
    }

    private func extractEmail(fromToken token: String) -> String? {
        guard let payload = ProbeUtilities.decodeJWTPayload(token) else { return nil }
        if let email = payload["email"] as? String { return email }
        if let profile = payload["https://api.openai.com/profile"] as? [String: Any],
           let email = profile["email"] as? String {
            return email
        }
        return nil
    }

    // MARK: - Remote Fetch

    private func fetchRemoteWhamUsage(profile: AccountProfile, creds: ResolvedCredentials) async -> UsageSnapshot {
        let url = URL(string: "https://chatgpt.com/backend-api/wham/usage")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ShadowTracker/1.0", forHTTPHeaderField: "User-Agent")
        if let accountId = creds.accountId, !accountId.isEmpty {
            request.setValue(accountId, forHTTPHeaderField: "ChatGPT-Account-Id")
        }

        return await UsageRequest.fetch(request, profile: profile, source: "Codex OAuth") { data in
            Self.parseWhamUsageResponse(data: data, accountID: profile.id, fallbackEmail: creds.email)
        }
    }

    /// Pure parser exposed for unit testing.
    public static func parseWhamUsageResponse(
        data: Data,
        accountID: UUID,
        fallbackEmail: String? = nil,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        var windows: [QuotaWindow] = []
        if let rateLimit = json["rate_limit"] as? [String: Any] {
            if let primary = rateLimit["primary_window"] as? [String: Any],
               let used = ProbeUtilities.percentage(primary["used_percent"]) {
                let duration = ProbeUtilities.doubleValue(primary["limit_window_seconds"]) ?? 18_000
                let resetAt = ProbeUtilities.parseEpochOrISO(primary["reset_at"])
                    ?? ProbeUtilities.doubleValue(primary["reset_after_seconds"]).map { now.addingTimeInterval($0) }
                windows.append(QuotaWindow(
                    id: "codex-session",
                    title: duration == 18_000 ? "5-Hour Session" : (duration == 604_800 ? "Weekly" : "Session"),
                    usedPercent: used,
                    windowDurationSeconds: duration,
                    resetsAt: resetAt
                ))
            }
            if let secondary = rateLimit["secondary_window"] as? [String: Any],
               let used = ProbeUtilities.percentage(secondary["used_percent"]) {
                let duration = ProbeUtilities.doubleValue(secondary["limit_window_seconds"]) ?? 604_800
                let resetAt = ProbeUtilities.parseEpochOrISO(secondary["reset_at"])
                    ?? ProbeUtilities.doubleValue(secondary["reset_after_seconds"]).map { now.addingTimeInterval($0) }
                windows.append(QuotaWindow(
                    id: "codex-weekly",
                    title: "Weekly",
                    usedPercent: used,
                    windowDurationSeconds: duration,
                    resetsAt: resetAt
                ))
            }
        }

        // Additional model-specific windows (e.g. code review / Spark)
        if let extras = json["additional_rate_limits"] as? [[String: Any]] {
            for (idx, item) in extras.enumerated() {
                let name = (item["limit_name"] as? String) ?? "Additional \(idx + 1)"
                if let rl = item["rate_limit"] as? [String: Any],
                   let primary = rl["primary_window"] as? [String: Any],
                   let used = ProbeUtilities.percentage(primary["used_percent"]) {
                    let duration = ProbeUtilities.doubleValue(primary["limit_window_seconds"])
                    let resetAt = ProbeUtilities.parseEpochOrISO(primary["reset_at"])
                    windows.append(QuotaWindow(
                        id: "codex-extra-\(idx)",
                        title: name,
                        usedPercent: used,
                        windowDurationSeconds: duration,
                        resetsAt: resetAt
                    ))
                }
            }
        }

        var creditsInfo: CreditsInfo?
        if let credits = json["credits"] as? [String: Any] {
            let balance = ProbeUtilities.doubleValue(credits["balance"]).flatMap { $0 >= 0 ? $0 : nil }
            // NSNumber also bridges 1 to Bool. Only accept a JSON boolean.
            let unlimited = (credits["unlimited"] as? NSNumber).map {
                CFGetTypeID($0) == CFBooleanGetTypeID() && $0.boolValue
            } ?? false
            if balance != nil || unlimited {
                creditsInfo = CreditsInfo(
                    remainingUSD: balance,
                    note: unlimited ? "Unlimited credits" : nil
                )
                creditsInfo?.unlimited = unlimited
            }
        }

        guard !windows.isEmpty || creditsInfo != nil else { return nil }
        let plan = (json["plan_type"] as? String)?.capitalized
        let email = (json["email"] as? String) ?? fallbackEmail

        return UsageSnapshot(
            accountID: accountID,
            provider: .codex,
            planName: plan,
            accountEmail: email,
            windows: windows,
            credits: creditsInfo,
            state: .ok,
            fetchedAt: now,
            sourceLabel: "Codex OAuth"
        )
    }
}
