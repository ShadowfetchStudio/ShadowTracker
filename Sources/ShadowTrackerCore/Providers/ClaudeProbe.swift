import Foundation

/// Probes Anthropic Claude Code usage via the OAuth usage API with local Keychain / file discovery.
public struct ClaudeProbe: ProviderProbe {
    public let kind: ProviderKind = .claude

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        let creds: ResolvedCredentials?
        if case .webSession = profile.authSource,
           let payload = await ProbeCredentials.webSession(for: profile) {
            if let token = ProbeCredentials.bearer(payload.accessToken) {
                creds = ResolvedCredentials(accessToken: token, subscriptionType: payload.planName, email: payload.email)
            } else if let cookie = payload.cookieHeader, !cookie.isEmpty,
                      cookie.rangeOfCharacter(from: .controlCharacters) == nil {
                return await legacyUsage(profile: profile, payload: payload, cookie: cookie)
            } else {
                creds = nil
            }
        } else {
            creds = resolveCredentials(for: profile)
        }
        guard let creds else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .claude,
                state: .authRequired(message: "Sign in to Claude or check the selected credentials."),
                sourceLabel: "Not Connected"
            )
        }
        return await fetchOAuthUsage(profile: profile, creds: creds)
    }

    /// Existing browser-cookie sessions may still show real usage. Never select
    /// the first of several organizations or count a stored cookie as verification.
    private func legacyUsage(profile: AccountProfile, payload: WebSessionPayload, cookie: String) async -> UsageSnapshot {
        let base = URL(string: "https://claude.ai/api/organizations")!
        func request(_ url: URL) -> URLRequest {
            var request = URLRequest(url: url)
            request.setValue(cookie, forHTTPHeaderField: "Cookie")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            return request
        }
        var id = payload.organizationID
        if id == nil,
           let (data, response) = try? await ProbeUtilities.session.data(for: request(base)),
           let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
           let organizations = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
           organizations.count == 1 {
            id = organizations.first?["uuid"] as? String
        }
        guard let id, UUID(uuidString: id) != nil else {
            return UsageSnapshot(accountID: profile.id, provider: .claude,
                                 state: .authRequired(message: "Sign in again to confirm your Claude organization."),
                                 sourceLabel: "Claude Web")
        }
        let usage = base.appendingPathComponent(id).appendingPathComponent("usage")
        return await UsageRequest.fetch(request(usage), profile: profile, source: "Claude Web") { data in
            var snapshot = Self.parseOAuthUsageResponse(data: data, accountID: profile.id, fallbackPlan: payload.planName)
            snapshot?.accountEmail = payload.email
            snapshot?.sourceLabel = "Claude Web"
            return snapshot
        }
    }

    private struct ResolvedCredentials {
        let accessToken: String
        let subscriptionType: String?
        var email: String?
    }

    private func resolveCredentials(for profile: AccountProfile) -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            let directory = ProviderKind.claude.defaultConfigDirectory
            if FileManager.default.fileExists(atPath: directory + "/.credentials.json") {
                return loadCredentialsFile(inDirectory: directory)
            }
            guard let raw = KeychainHelper.readSecret(service: "Claude Code-credentials") else { return nil }
            return parseCredentialsJSON(Data(raw.utf8))
        case .customDirectory(let path):
            return loadCredentialsFile(inDirectory: ProbeUtilities.expandPath(path))
        case .cliProfile(_, let env):
            let dir = env["CLAUDE_CONFIG_DIR"].map(ProbeUtilities.expandPath) ?? ProviderKind.claude.defaultConfigDirectory
            return loadCredentialsFile(inDirectory: dir)
        case .keychain(let service, let account):
            guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
            if let parsed = parseCredentialsJSON(Data(raw.utf8)) { return parsed }
            guard let token = ProbeCredentials.bearer(raw) else { return nil }
            return ResolvedCredentials(accessToken: token, subscriptionType: nil)
        case .manualToken:
            guard let token = ProbeCredentials.manualToken(for: profile) else { return nil }
            return ResolvedCredentials(accessToken: token, subscriptionType: nil)
        case .webSession:
            return nil
        case .multiAccountFile(let path, let key):
            let url = URL(fileURLWithPath: ProbeUtilities.expandPath(path))
            guard let data = try? Data(contentsOf: url), let creds = parseCredentialsJSON(data),
                  ProbeCredentials.matches(key, identifiers: creds.email) else { return nil }
            return creds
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
        guard let accessToken = ProbeCredentials.bearer((oauth["accessToken"] as? String) ?? (oauth["access_token"] as? String)) else {
            return nil
        }
        let sub = (oauth["subscriptionType"] as? String)?.capitalized
        return ResolvedCredentials(accessToken: accessToken, subscriptionType: sub, email: oauth["email"] as? String)
    }

    private func fetchOAuthUsage(profile: AccountProfile, creds: ResolvedCredentials) async -> UsageSnapshot {
        let url = URL(string: "https://api.anthropic.com/api/oauth/usage?cedar_ember=1")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("claude-code/2.1.0", forHTTPHeaderField: "User-Agent")

        return await UsageRequest.fetch(request, profile: profile, source: "Claude OAuth") { data in
            var snapshot = Self.parseOAuthUsageResponse(
                data: data, accountID: profile.id, fallbackPlan: creds.subscriptionType
            )
            snapshot?.accountEmail = creds.email
            return snapshot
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
