import Foundation

/// Probes xAI Grok / SuperGrok / Grok CLI usage via the billing & read-only remaining resets endpoints.
/// Only ShadowTracker-owned sessions are refreshed. CLI sessions are read-only.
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
                state: .authRequired(message: profile.repairsInEditor
                    ? "Choose Edit Connection to check your profile or update your token."
                    : "Click Sign In to authenticate Grok via your browser."),
                sourceLabel: "Not Connected"
            )
        }

        // The extra reset count is useful only for an accepted, matching account.
        // A rejection, malformed bill or cancelled poll must stop at the billing call.
        var snapshot = await fetchBilling(profile: profile, creds: creds)
        guard !Task.isCancelled, snapshot.state == .ok else { return snapshot }
        // An optional reset request can rate-limit the next poll without
        // invalidating a successful billing response.
        let resets = await fetchBankedResets(accessToken: creds.accessToken)
        snapshot.retryAfter = resets.retryAfter
        if let bankedResets = resets.count, bankedResets > 0 {
            var credits = snapshot.credits ?? CreditsInfo()
            credits.bankedResets = bankedResets
            snapshot.credits = credits
        }
        return snapshot
    }

    struct ResolvedCredentials {
        let accessToken: String
        let email: String?
    }

    private func resolveCredentials(for profile: AccountProfile) async -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            return loadAuthJSON(inDirectory: ProviderKind.grok.defaultConfigDirectory, email: profile.accountIdentifier)
        case .customDirectory(let path):
            return loadAuthJSON(inDirectory: ProbeUtilities.expandPath(path), email: profile.accountIdentifier)
        case .cliProfile(_, let env):
            let dir = env["GROK_HOME"].map(ProbeUtilities.expandPath) ?? ProviderKind.grok.defaultConfigDirectory
            return loadAuthJSON(inDirectory: dir, email: profile.accountIdentifier)
        case .manualToken:
            guard let token = ProbeCredentials.manualToken(for: profile) else { return nil }
            return ResolvedCredentials(accessToken: token, email: nil)
        case .webSession:
            guard let payload = await ProbeCredentials.webSession(for: profile),
                  let token = ProbeCredentials.bearer(payload.accessToken) else { return nil }
            return ResolvedCredentials(accessToken: token, email: payload.email)
        case .keychain(let service, let account):
            guard let token = ProbeCredentials.bearer(KeychainHelper.readSecret(service: service, account: account)) else { return nil }
            return ResolvedCredentials(accessToken: token, email: nil)
        case .multiAccountFile(let path, let key):
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: ProbeUtilities.expandPath(path))) else { return nil }
            return parseAuthData(data, key: key.isEmpty ? nil : key, email: profile.accountIdentifier)
        }
    }

    private func loadAuthJSON(inDirectory directory: String, email: String?) -> ResolvedCredentials? {
        let url = URL(fileURLWithPath: directory).appendingPathComponent("auth.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parseAuthData(data, email: email)
    }

    func parseAuthData(_ data: Data, key: String? = nil, email: String? = nil) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        func credentials(_ entry: [String: Any]) -> ResolvedCredentials? {
            guard let token = ProbeCredentials.bearer((entry["access_token"] as? String) ?? (entry["accessToken"] as? String)) else { return nil }
            let email = (entry["email"] as? String) ?? (ProbeUtilities.decodeJWTPayload(token)?["email"] as? String)
            return ResolvedCredentials(accessToken: token, email: email)
        }

        // CLI auth files can contain several issuer::client_id entries. Do not
        // select whichever one happened to be first in dictionary iteration.
        if let direct = credentials(root) {
            return ProbeCredentials.matches(key ?? "", identifiers: direct.email, root["id"] as? String) ? direct : nil
        }
        let entries = root.compactMap { name, value -> ResolvedCredentials? in
            guard let fields = value as? [String: Any], let entry = credentials(fields) else { return nil }
            if let key, name != key && entry.email?.caseInsensitiveCompare(key) != .orderedSame { return nil }
            return entry
        }
        if entries.count == 1 { return entries.first }
        guard key == nil, let email else { return nil }
        let matching = entries.filter { $0.email?.caseInsensitiveCompare(email) == .orderedSame }
        return matching.count == 1 ? matching.first : nil
    }

    private func fetchBilling(profile: AccountProfile, creds: ResolvedCredentials) async -> UsageSnapshot {
        let url = URL(string: Self.billingURL)!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ShadowTracker/1.0", forHTTPHeaderField: "User-Agent")

        return await UsageRequest.fetch(request, profile: profile, source: "Grok Billing") { data in
            Self.parseBillingResponse(data: data, accountID: profile.id, email: creds.email)
        }
    }

    private func fetchBankedResets(accessToken: String) async -> (count: Int?, retryAfter: Date?) {
        guard !Task.isCancelled, let url = URL(string: Self.remainingResetsURL) else { return (nil, nil) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            let http = response as? HTTPURLResponse
            guard let http, (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return (nil, UsageRequest.retryDeadline(for: http))
            }
            let count = (json["remainingResets"] as? Int) ?? (json["remaining_resets"] as? Int)
            return (count, nil)
        } catch {
            return (nil, nil)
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
            if let reported = weekly["used_percent"] ?? weekly["percent_used"] {
                usedPercent = ProbeUtilities.percentage(reported)
            } else {
                usedPercent = ProbeUtilities.percentage(used: weekly["used"], limit: weekly["limit"])
            }
            if let usedPercent, let reset = WindowReset(weekly["reset_at"], weekly["resets_at"]) {
                windows.append(QuotaWindow(
                    id: "grok-weekly",
                    title: "Weekly Pool",
                    usedPercent: usedPercent,
                    windowDurationSeconds: 604_800,
                    resetsAt: reset.date
                ))
            }
        }

        // Monthly spend / billing cap
        var credits: CreditsInfo?
        let monthly = json["monthly"] as? [String: Any]
        let usedCents = ProbeUtilities.doubleValue(json["monthly_used_cents"] ?? json["used_cents"] ?? monthly?["used_cents"])
        let limitCents = ProbeUtilities.doubleValue(json["monthly_limit_cents"] ?? json["limit_cents"] ?? monthly?["limit_cents"])
        if let usedCents, let limitCents,
           let pct = ProbeUtilities.percentage(used: usedCents, limit: limitCents),
           let reset = WindowReset(json["billing_cycle_end"], json["reset_at"], json["resets_at"],
                                   monthly?["billing_cycle_end"], monthly?["reset_at"], monthly?["resets_at"]) {
            let usedUSD = usedCents / 100.0
            let limitUSD = limitCents / 100.0
            windows.append(QuotaWindow(
                id: "grok-monthly",
                title: "Monthly Cap",
                usedPercent: pct,
                windowDurationSeconds: 30 * 86_400,
                resetsAt: reset.date,
                detail: String(format: "$%.2f / $%.2f", usedUSD, limitUSD)
            ))
            credits = CreditsInfo(
                usedUSD: usedUSD,
                limitUSD: limitUSD,
                remainingUSD: max(0, limitUSD - usedUSD)
            )
        }

        guard !windows.isEmpty else { return nil }
        let plan = (json["plan"] as? String) ?? (json["tier"] as? String)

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
