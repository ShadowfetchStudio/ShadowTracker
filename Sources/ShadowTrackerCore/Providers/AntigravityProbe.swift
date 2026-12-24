import Foundation

/// Probes Google Antigravity (`agy`) shared Gemini & Claude+GPT quota pools.
public struct AntigravityProbe: ProviderProbe {
    public let kind: ProviderKind = .antigravity

    private static let endpoint = "https://daily-cloudcode-pa.googleapis.com/v1internal:fetchAvailableModels"
    private static let userAgent = "antigravity/1.15.8 darwin/arm64"

    public init() {}

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        guard let creds = resolveCredentials(for: profile) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .antigravity,
                state: .authRequired(message: "Sign in to Antigravity (`agy`) or add credentials.json."),
                sourceLabel: "Not Connected"
            )
        }

        if let snapshot = await fetchAvailableModels(profile: profile, accessToken: creds.accessToken, email: creds.email) {
            return snapshot
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .antigravity,
            accountEmail: creds.email,
            state: .error(message: "Unable to query Antigravity quota pool. Token may need refresh."),
            sourceLabel: "Antigravity"
        )
    }

    private struct ResolvedCredentials {
        let accessToken: String
        let email: String?
    }

    private func resolveCredentials(for profile: AccountProfile) -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            let defaultFile = "\(NSHomeDirectory())/.antigravity_cockpit/credentials.json"
            if let fromFile = loadFromCockpitFile(path: defaultFile, accountKey: profile.accountIdentifier) {
                return fromFile
            }
            return loadFromKeychain(service: "gemini", account: "antigravity")
        case .multiAccountFile(let path, let accountKey):
            return loadFromCockpitFile(path: ProbeUtilities.expandPath(path), accountKey: accountKey)
        case .customDirectory(let path):
            let expanded = ProbeUtilities.expandPath(path)
            let filePath = expanded.hasSuffix(".json") ? expanded : "\(expanded)/credentials.json"
            return loadFromCockpitFile(path: filePath, accountKey: profile.accountIdentifier)
        case .keychain(let service, let account):
            return loadFromKeychain(service: service, account: account)
        case .manualToken(let key):
            guard let token = KeychainHelper.readSecret(service: KeychainHelper.shadowTrackerService, account: key),
                  !token.isEmpty else { return nil }
            return ResolvedCredentials(accessToken: token, email: profile.accountIdentifier)
        case .webSession(let key):
            guard let payload = WebSessionPayload.load(keychainAccount: key),
                  let token = payload.accessToken, !token.isEmpty else { return nil }
            return ResolvedCredentials(accessToken: token, email: payload.email ?? profile.accountIdentifier)
        case .cliProfile:
            return loadFromKeychain(service: "gemini", account: "antigravity")
        }
    }

    private func loadFromCockpitFile(path: String, accountKey: String?) -> ResolvedCredentials? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let root = try? JSONSerialization.jsonObject(with: data) else {
            return nil
        }

        // Supports either { "accounts": [ { email, access_token / accessToken } ] } or keyed dict { "user@email": { ... } }
        if let dict = root as? [String: Any] {
            if let accounts = dict["accounts"] as? [[String: Any]] {
                let match = accountKey.flatMap { key in
                    accounts.first { ($0["email"] as? String) == key || ($0["id"] as? String) == key }
                } ?? accounts.first
                if let match, let token = extractToken(from: match) {
                    return ResolvedCredentials(accessToken: token, email: match["email"] as? String ?? accountKey)
                }
            } else if let accountKey, let entry = dict[accountKey] as? [String: Any], let token = extractToken(from: entry) {
                return ResolvedCredentials(accessToken: token, email: accountKey)
            } else if let token = extractToken(from: dict) {
                return ResolvedCredentials(accessToken: token, email: dict["email"] as? String ?? accountKey)
            } else if let first = dict.first, let entry = first.value as? [String: Any], let token = extractToken(from: entry) {
                return ResolvedCredentials(accessToken: token, email: first.key)
            }
        }
        return nil
    }

    private func loadFromKeychain(service: String, account: String?) -> ResolvedCredentials? {
        guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
        if let data = raw.data(using: .utf8),
           let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let token = extractToken(from: dict) {
            return ResolvedCredentials(accessToken: token, email: dict["email"] as? String)
        }
        return ResolvedCredentials(accessToken: raw, email: account)
    }

    private func extractToken(from dict: [String: Any]) -> String? {
        if let token = dict["access_token"] as? String, !token.isEmpty { return token }
        if let token = dict["accessToken"] as? String, !token.isEmpty { return token }
        if let nested = dict["token"] as? [String: Any] {
            return extractToken(from: nested)
        }
        return nil
    }

    private func fetchAvailableModels(profile: AccountProfile, accessToken: String, email: String?) async -> UsageSnapshot? {
        guard let url = URL(string: Self.endpoint) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = Data("{}".utf8)

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return Self.parseFetchAvailableModelsResponse(
                data: data,
                accountID: profile.id,
                email: email
            )
        } catch {
            return nil
        }
    }

    /// Pure parser exposed for unit testing.
    public static func parseFetchAvailableModelsResponse(
        data: Data,
        accountID: UUID,
        email: String? = nil,
        now: Date = Date()
    ) -> UsageSnapshot? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = json["models"] as? [String: [String: Any]] else {
            return nil
        }

        // Group models into Gemini vs Claude + GPT shared pools (matching `agy /usage`).
        var geminiMinRemaining: Double?
        var geminiReset: Date?
        var claudeGPTMinRemaining: Double?
        var claudeGPTReset: Date?

        for (modelID, payload) in models {
            let lower = modelID.lowercased()
            if lower.hasPrefix("tab_") || lower.hasPrefix("chat_") { continue }
            guard let quotaInfo = payload["quotaInfo"] as? [String: Any],
                  let remainingFraction = ProbeUtilities.doubleValue(quotaInfo["remainingFraction"]) else {
                continue
            }
            let reset = ProbeUtilities.parseISO8601(quotaInfo["resetTime"] as? String)

            if lower.contains("gemini") {
                if geminiMinRemaining == nil || remainingFraction < geminiMinRemaining! {
                    geminiMinRemaining = remainingFraction
                    geminiReset = reset
                }
            } else if lower.contains("claude") || lower.contains("gpt") || lower.contains("opus") || lower.contains("sonnet") {
                if claudeGPTMinRemaining == nil || remainingFraction < claudeGPTMinRemaining! {
                    claudeGPTMinRemaining = remainingFraction
                    claudeGPTReset = reset
                }
            }
        }

        var windows: [QuotaWindow] = []
        if let rem = geminiMinRemaining {
            let duration = inferWindowDuration(resetAt: geminiReset, now: now)
            windows.append(QuotaWindow(
                id: "agy-gemini",
                title: "Gemini Pool",
                usedPercent: (1.0 - min(max(rem, 0), 1)) * 100.0,
                windowDurationSeconds: duration,
                resetsAt: geminiReset,
                detail: duration <= 21_600 ? "5-Hour Window" : "Weekly Window"
            ))
        }
        if let rem = claudeGPTMinRemaining {
            let duration = inferWindowDuration(resetAt: claudeGPTReset, now: now)
            windows.append(QuotaWindow(
                id: "agy-claude-gpt",
                title: "Claude + GPT Pool",
                usedPercent: (1.0 - min(max(rem, 0), 1)) * 100.0,
                windowDurationSeconds: duration,
                resetsAt: claudeGPTReset,
                detail: duration <= 21_600 ? "5-Hour Window" : "Weekly Window"
            ))
        }

        return UsageSnapshot(
            accountID: accountID,
            provider: .antigravity,
            planName: "Antigravity",
            accountEmail: email,
            windows: windows,
            state: .ok,
            fetchedAt: now,
            sourceLabel: "Antigravity Cloud"
        )
    }

    private static func inferWindowDuration(resetAt: Date?, now: Date) -> TimeInterval {
        guard let resetAt else { return 18_000 }
        let delta = resetAt.timeIntervalSince(now)
        return delta <= 6 * 3600 ? 18_000 : 604_800
    }
}
