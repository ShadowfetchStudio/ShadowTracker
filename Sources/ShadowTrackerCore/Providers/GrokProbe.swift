import Foundation

/// Probes xAI Grok / SuperGrok / Grok CLI usage via the billing & read-only remaining resets endpoints.
/// Never refreshes OIDC refresh tokens independently so we never race with `grok` CLI rotation.
public struct GrokProbe: ProviderProbe {
    public let kind: ProviderKind = .grok

    private static let billingURL = "https://cli-chat-proxy.grok.com/v1/billing"
    private static let remainingResetsURL = "https://grok.com/prod_mc_billing.ConsumerUiSvc/GetRemainingResets"

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        guard let creds = await resolveCredentials(for: profile) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .grok,
                state: .authRequired(message: "Click Sign In to authenticate Grok via your browser."),
                sourceLabel: "Not Connected"
            )
        }

        async let billingResult = fetchBilling(accessToken: creds.accessToken)
        async let resetsResult = fetchBankedResets(accessToken: creds.accessToken)

        let (billingData, bankedResets) = await (billingResult, resetsResult)

        if let billingData,
           var snapshot = Self.parseBillingResponse(data: billingData, accountID: profile.id, email: creds.email) {
            if let bankedResets, bankedResets > 0 {
                var credits = snapshot.credits ?? CreditsInfo()
                credits.bankedResets = bankedResets
                snapshot.credits = credits
            }
            return snapshot
        }

        if case .webSession(let key) = profile.authSource,
           let payload = WebSessionPayload.load(keychainAccount: key),
           let cookie = payload.cookieHeader, !cookie.isEmpty {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .grok,
                planName: payload.planName ?? "SuperGrok",
                accountEmail: payload.email ?? profile.accountIdentifier,
                windows: [],
                state: .localOnly(reason: "Signed in via web. Run `grok` CLI for detailed billing meters."),
                sourceLabel: "Grok Web"
            )
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .grok,
            accountEmail: creds.email,
            state: .error(message: "Unable to fetch Grok billing quota. Run `grok` to refresh your session."),
            sourceLabel: "Grok CLI"
        )
    }

    private struct ResolvedCredentials {
        let accessToken: String
        let email: String?
    }

    private func resolveCredentials(for profile: AccountProfile) async -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            return loadAuthJSON(inDirectory: ProviderKind.grok.defaultConfigDirectory)
        case .customDirectory(let path):
            return loadAuthJSON(inDirectory: ProbeUtilities.expandPath(path))
        case .cliProfile(_, let env):
            let dir = env["GROK_HOME"].map(ProbeUtilities.expandPath) ?? ProviderKind.grok.defaultConfigDirectory
            return loadAuthJSON(inDirectory: dir)
        case .manualToken(let key):
            guard let token = KeychainHelper.readSecret(service: KeychainHelper.shadowTrackerService, account: key),
                  !token.isEmpty else { return nil }
            return ResolvedCredentials(accessToken: token, email: profile.accountIdentifier)
        case .webSession(let key):
            guard let loaded = WebSessionPayload.load(keychainAccount: key) else { return nil }
            let payload = await OAuthManager.refreshIfNeeded(provider: .grok, payload: loaded, profileID: profile.id)
            if let token = payload.accessToken, !token.isEmpty {
                return ResolvedCredentials(accessToken: token, email: payload.email ?? profile.accountIdentifier)
            }
            if let cookie = payload.cookieHeader, !cookie.isEmpty {
                return ResolvedCredentials(accessToken: cookie, email: payload.email ?? profile.accountIdentifier)
            }
            return nil
        case .keychain(let service, let account):
            guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
            return ResolvedCredentials(accessToken: raw, email: account)
        case .multiAccountFile(let path, _):
            let expanded = ProbeUtilities.expandPath(path)
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: expanded)) else { return nil }
            return parseAuthData(data)
        }
    }

    private func loadAuthJSON(inDirectory directory: String) -> ResolvedCredentials? {
        let url = URL(fileURLWithPath: directory).appendingPathComponent("auth.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parseAuthData(data)
    }

    private func parseAuthData(_ data: Data) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let directToken = (root["access_token"] as? String) ?? (root["accessToken"] as? String), !directToken.isEmpty {
            return ResolvedCredentials(accessToken: directToken, email: root["email"] as? String)
        }
        // Standard `~/.grok/auth.json` is keyed by `issuer::client_id`.
        for (_, value) in root {
            if let entry = value as? [String: Any],
               let token = (entry["access_token"] as? String) ?? (entry["accessToken"] as? String),
               !token.isEmpty {
                let email = (entry["email"] as? String)
                    ?? (ProbeUtilities.decodeJWTPayload(token)?["email"] as? String)
                return ResolvedCredentials(accessToken: token, email: email)
            }
        }
        return nil
    }

    private func fetchBilling(accessToken: String) async -> Data? {
        guard let url = URL(string: Self.billingURL) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ShadowTracker/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return data
        } catch {
            return nil
        }
    }

    private func fetchBankedResets(accessToken: String) async -> Int? {
        guard let url = URL(string: Self.remainingResetsURL) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            if let count = json["remainingResets"] as? Int { return count }
            if let count = json["remaining_resets"] as? Int { return count }
            return nil
        } catch {
            return nil
        }
    }

    /// Pure parser exposed for unit testing.
    public static func parseBillingResponse(
        data: Data,
        accountID: UUID,
        email: String? = nil,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        var windows: [QuotaWindow] = []

        // Weekly pool (percent or used/limit cents/credits)
        if let weekly = (json["weekly"] as? [String: Any]) ?? (json["weekly_usage"] as? [String: Any]) {
            let usedPercent: Double?
            if let pct = ProbeUtilities.doubleValue(weekly["used_percent"] ?? weekly["percent_used"]) {
                usedPercent = pct
            } else if let used = ProbeUtilities.doubleValue(weekly["used"]),
                      let limit = ProbeUtilities.doubleValue(weekly["limit"]), limit > 0 {
                usedPercent = (used / limit) * 100.0
            } else {
                usedPercent = nil
            }
            if let usedPercent {
                let resetAt = ProbeUtilities.parseEpochOrISO(weekly["reset_at"] ?? weekly["resets_at"])
                windows.append(QuotaWindow(
                    id: "grok-weekly",
                    title: "Weekly Pool",
                    usedPercent: usedPercent,
                    windowDurationSeconds: 604_800,
                    resetsAt: resetAt
                ))
            }
        }

        // Monthly spend / billing cap
        var credits: CreditsInfo?
        let usedCents = ProbeUtilities.doubleValue(json["monthly_used_cents"] ?? json["used_cents"] ?? (json["monthly"] as? [String: Any])?["used_cents"])
        let limitCents = ProbeUtilities.doubleValue(json["monthly_limit_cents"] ?? json["limit_cents"] ?? (json["monthly"] as? [String: Any])?["limit_cents"])
        if let usedCents, let limitCents, limitCents > 0 {
            let usedUSD = usedCents / 100.0
            let limitUSD = limitCents / 100.0
            let pct = (usedCents / limitCents) * 100.0
            let resetAt = ProbeUtilities.parseEpochOrISO(json["billing_cycle_end"] ?? json["reset_at"])
            windows.append(QuotaWindow(
                id: "grok-monthly",
                title: "Monthly Cap",
                usedPercent: pct,
                windowDurationSeconds: 30 * 86_400,
                resetsAt: resetAt,
                detail: String(format: "$%.2f / $%.2f", usedUSD, limitUSD)
            ))
            credits = CreditsInfo(
                usedUSD: usedUSD,
                limitUSD: limitUSD,
                remainingUSD: max(0, limitUSD - usedUSD)
            )
        }

        let plan = (json["plan"] as? String) ?? (json["tier"] as? String) ?? "SuperGrok"

        return UsageSnapshot(
            accountID: accountID,
            provider: .grok,
            planName: plan,
            accountEmail: (json["email"] as? String) ?? email,
            windows: windows,
            credits: credits,
            state: .ok,
            fetchedAt: now,
            sourceLabel: "Grok Billing"
        )
    }
}
