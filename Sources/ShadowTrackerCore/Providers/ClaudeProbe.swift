import Foundation

/// Probes Anthropic Claude Code usage via the OAuth usage API with local Keychain / file discovery.
public struct ClaudeProbe: ProviderProbe {
    public let kind: ProviderKind = .claude

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        if case .webSession(let key) = profile.authSource {
            return await fetchWebSessionUsage(profile: profile, keychainAccount: key)
        }

        guard let creds = resolveCredentials(for: profile) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                state: .authRequired(message: "Sign in to Claude to verify this account."),
                sourceLabel: "Not Connected"
            )
        }

        if let snapshot = await fetchOAuthUsage(profile: profile, creds: creds) {
            return snapshot
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .claude,
            planName: creds.subscriptionType,
            state: .error(message: "Could not reach Claude usage API. Sign in again to refresh credentials."),
            sourceLabel: "Claude OAuth"
        )
    }

    private func fetchWebSessionUsage(profile: AccountProfile, keychainAccount: String) async -> UsageSnapshot {
        guard let loaded = WebSessionPayload.load(keychainAccount: keychainAccount) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                state: .authRequired(message: "Click Sign In to authenticate your Claude account via your browser."),
                sourceLabel: "Not Connected"
            )
        }

        // Preferred path: real OAuth 2.0 PKCE access token (with automatic refresh)
        let payload = await OAuthManager.refreshIfNeeded(provider: .claude, payload: loaded, profileID: profile.id)
        if let token = payload.accessToken, !token.isEmpty {
            let creds = ResolvedCredentials(accessToken: token, subscriptionType: payload.planName)
            if var snap = await fetchOAuthUsage(profile: profile, creds: creds) {
                snap.accountEmail = payload.email ?? profile.accountIdentifier
                return snap
            }
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                planName: payload.planName,
                accountEmail: payload.email,
                state: .error(message: "Claude OAuth usage endpoint returned an error or rate limit. Try refreshing shortly."),
                sourceLabel: "Claude OAuth"
            )
        }

        guard let cookieHeader = payload.cookieHeader, !cookieHeader.isEmpty else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                state: .authRequired(message: "Session expired. Click Sign In to authenticate Claude again."),
                sourceLabel: "Not Connected"
            )
        }

        var orgID = payload.organizationID
        var planName = payload.planName
        if orgID == nil, let orgURL = URL(string: "https://claude.ai/api/organizations") {
            var orgReq = URLRequest(url: orgURL)
            orgReq.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
            orgReq.setValue("application/json", forHTTPHeaderField: "Accept")
            if let (data, resp) = try? await ProbeUtilities.session.data(for: orgReq),
               let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
               let first = arr.first {
                orgID = first["uuid"] as? String
                planName = (first["rate_limit_tier"] as? String) ?? planName
            }
        }

        if let orgID, let url = URL(string: "https://claude.ai/api/organizations/\(orgID)/usage") {
            var req = URLRequest(url: url)
            req.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            if let (data, resp) = try? await ProbeUtilities.session.data(for: req),
               let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
               var snap = Self.parseOAuthUsageResponse(data: data, accountID: profile.id, fallbackPlan: planName) {
                snap.accountEmail = payload.email
                snap.sourceLabel = "Claude Web"
                return snap
            }
        }

        // Session verified even if usage endpoint format changed
        if orgID != nil || payload.email != nil {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                planName: planName ?? "Claude",
                accountEmail: payload.email,
                windows: [],
                state: .localOnly(reason: "Signed in and verified. Quota windows will appear once active."),
                sourceLabel: "Claude Web"
            )
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .claude,
            state: .authRequired(message: "Claude session expired. Click Sign In to re-verify."),
            sourceLabel: "Claude Web"
        )
    }

    private struct ResolvedCredentials {
        let accessToken: String
        let subscriptionType: String?
    }

    private func resolveCredentials(for profile: AccountProfile) -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            if let fileCreds = loadCredentialsFile(inDirectory: ProviderKind.claude.defaultConfigDirectory) {
                return fileCreds
            }
            if let raw = KeychainHelper.readSecret(service: "Claude Code-credentials"),
               let data = raw.data(using: .utf8),
               let parsed = parseCredentialsJSON(data) {
                return parsed
            }
            return nil
        case .customDirectory(let path):
            return loadCredentialsFile(inDirectory: ProbeUtilities.expandPath(path))
        case .cliProfile(_, let env):
            let dir = env["CLAUDE_CONFIG_DIR"].map(ProbeUtilities.expandPath) ?? ProviderKind.claude.defaultConfigDirectory
            return loadCredentialsFile(inDirectory: dir)
        case .keychain(let service, let account):
            guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
            if let data = raw.data(using: .utf8), let parsed = parseCredentialsJSON(data) {
                return parsed
            }
            return ResolvedCredentials(accessToken: raw, subscriptionType: nil)
        case .manualToken(let key):
            guard let token = KeychainHelper.readSecret(service: KeychainHelper.shadowTrackerService, account: key),
                  !token.isEmpty else { return nil }
            return ResolvedCredentials(accessToken: token, subscriptionType: nil)
        case .webSession(let key):
            guard let payload = WebSessionPayload.load(keychainAccount: key),
                  let token = payload.accessToken, !token.isEmpty else { return nil }
            return ResolvedCredentials(accessToken: token, subscriptionType: payload.planName)
        case .multiAccountFile(let path, _):
            let expanded = ProbeUtilities.expandPath(path)
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: expanded)) else { return nil }
            return parseCredentialsJSON(data)
        }
    }

    private func loadCredentialsFile(inDirectory directory: String) -> ResolvedCredentials? {
        let url = URL(fileURLWithPath: directory).appendingPathComponent(".credentials.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parseCredentialsJSON(data)
    }

    private func parseCredentialsJSON(_ data: Data) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let oauth = (root["claudeAiOauth"] as? [String: Any]) ?? root
        guard let accessToken = (oauth["accessToken"] as? String) ?? (oauth["access_token"] as? String),
              !accessToken.isEmpty else {
            return nil
        }
        let sub = (oauth["subscriptionType"] as? String)?.capitalized
        return ResolvedCredentials(accessToken: accessToken, subscriptionType: sub)
    }

    private func fetchOAuthUsage(profile: AccountProfile, creds: ResolvedCredentials) async -> UsageSnapshot? {
        guard let url = URL(string: "https://api.anthropic.com/api/oauth/usage?cedar_ember=1") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("claude-code/2.1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return Self.parseOAuthUsageResponse(
                data: data,
                accountID: profile.id,
                fallbackPlan: creds.subscriptionType
            )
        } catch {
            return nil
        }
    }

    /// Pure parser exposed for unit testing.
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
                  let utilization = ProbeUtilities.doubleValue(dict["utilization"]) else {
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
            let usedUSD = usedCents.map { $0 / 100.0 }
            let limitUSD = limitCents.map { $0 / 100.0 }
            creditsInfo = CreditsInfo(
                usedUSD: usedUSD,
                limitUSD: limitUSD,
                remainingUSD: (usedUSD != nil && limitUSD != nil) ? max(0, limitUSD! - usedUSD!) : nil,
                note: "Extra Usage enabled"
            )
        }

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
