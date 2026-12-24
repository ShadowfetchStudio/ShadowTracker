import Foundation

/// Probes OpenAI Codex / ChatGPT subscription usage via `wham/usage` with local session fallback.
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

        if let snapshot = await fetchRemoteWhamUsage(profile: profile, creds: creds) {
            return snapshot
        }

        // Fallback to local session activity so the user still gets visibility offline.
        if let local = scanLocalSessions(profile: profile, directory: creds.directory, email: creds.email) {
            return local
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .codex,
            accountEmail: creds.email,
            state: .error(message: "Unable to reach Codex usage endpoint. Token may need refresh via `codex`."),
            sourceLabel: "Codex API"
        )
    }

    // MARK: - Credentials

    private struct ResolvedCredentials {
        let accessToken: String
        let accountId: String?
        let email: String?
        let directory: String?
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
        case .manualToken(let key):
            guard let token = KeychainHelper.readSecret(service: KeychainHelper.shadowTrackerService, account: key),
                  !token.isEmpty else { return nil }
            let email = extractEmail(fromToken: token)
            return ResolvedCredentials(accessToken: token, accountId: nil, email: email, directory: nil)
        case .webSession(let key):
            guard let loaded = WebSessionPayload.load(keychainAccount: key) else { return nil }
            let payload = await OAuthManager.refreshIfNeeded(provider: .codex, payload: loaded, profileID: profile.id)
            guard let token = payload.accessToken, !token.isEmpty else { return nil }
            return ResolvedCredentials(
                accessToken: token,
                accountId: payload.organizationID,
                email: payload.email ?? extractEmail(fromToken: token),
                directory: nil
            )
        case .keychain(let service, let account):
            guard let raw = KeychainHelper.readSecret(service: service, account: account) else { return nil }
            if let data = raw.data(using: .utf8), let parsed = parseAuthData(data, directory: nil) {
                return parsed
            }
            return ResolvedCredentials(accessToken: raw, accountId: nil, email: extractEmail(fromToken: raw), directory: nil)
        case .multiAccountFile(let path, _):
            let expanded = ProbeUtilities.expandPath(path)
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: expanded)) else { return nil }
            return parseAuthData(data, directory: URL(fileURLWithPath: expanded).deletingLastPathComponent().path)
        }
    }

    private func loadAuthJSON(inDirectory directory: String) -> ResolvedCredentials? {
        let url = URL(fileURLWithPath: directory).appendingPathComponent("auth.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parseAuthData(data, directory: directory)
    }

    private func parseAuthData(_ data: Data, directory: String?) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let tokens = root["tokens"] as? [String: Any] ?? root
        guard let accessToken = (tokens["access_token"] as? String) ?? (root["access_token"] as? String),
              !accessToken.isEmpty else {
            return nil
        }
        let accountId = (tokens["account_id"] as? String) ?? (root["account_id"] as? String)
        let idToken = (tokens["id_token"] as? String) ?? (root["id_token"] as? String)
        let email = extractEmail(fromToken: idToken ?? accessToken)
        return ResolvedCredentials(accessToken: accessToken, accountId: accountId, email: email, directory: directory)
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

    private func fetchRemoteWhamUsage(profile: AccountProfile, creds: ResolvedCredentials) async -> UsageSnapshot? {
        guard let url = URL(string: "https://chatgpt.com/backend-api/wham/usage") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("ShadowTracker/1.0", forHTTPHeaderField: "User-Agent")
        if let accountId = creds.accountId, !accountId.isEmpty {
            request.setValue(accountId, forHTTPHeaderField: "ChatGPT-Account-Id")
        }

        do {
            let (data, response) = try await ProbeUtilities.session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            return Self.parseWhamUsageResponse(
                data: data,
                accountID: profile.id,
                fallbackEmail: creds.email
            )
        } catch {
            return nil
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
               let used = ProbeUtilities.doubleValue(primary["used_percent"]) {
                let duration = ProbeUtilities.doubleValue(primary["limit_window_seconds"]) ?? 18_000
                let resetAt = ProbeUtilities.parseEpochOrISO(primary["reset_at"])
                    ?? ProbeUtilities.doubleValue(primary["reset_after_seconds"]).map { now.addingTimeInterval($0) }
                windows.append(QuotaWindow(
                    id: "codex-session",
                    title: duration <= 21_600 ? "5-Hour Session" : "Session",
                    usedPercent: used,
                    windowDurationSeconds: duration,
                    resetsAt: resetAt
                ))
            }
            if let secondary = rateLimit["secondary_window"] as? [String: Any],
               let used = ProbeUtilities.doubleValue(secondary["used_percent"]) {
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
                   let used = ProbeUtilities.doubleValue(primary["used_percent"]) {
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
            let balance = ProbeUtilities.doubleValue(credits["balance"])
            let unlimited = (credits["unlimited"] as? Bool) ?? false
            if balance != nil || unlimited {
                creditsInfo = CreditsInfo(
                    remainingUSD: balance,
                    note: unlimited ? "Unlimited credits" : nil
                )
            }
        }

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

    // MARK: - Local Fallback

    private func scanLocalSessions(profile: AccountProfile, directory: String?, email: String?) -> UsageSnapshot? {
        guard let directory else { return nil }
        let sessionsURL = URL(fileURLWithPath: directory).appendingPathComponent("sessions")
        guard FileManager.default.fileExists(atPath: sessionsURL.path) else { return nil }

        let cutoff = Date().addingTimeInterval(-5 * 3600)
        var recentFiles = 0
        if let enumerator = FileManager.default.enumerator(
            at: sessionsURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) {
            for case let fileURL as URL in enumerator where fileURL.pathExtension == "jsonl" {
                if let values = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey]),
                   let mod = values.contentModificationDate,
                   mod >= cutoff {
                    recentFiles += 1
                }
            }
        }

        return UsageSnapshot(
            accountID: profile.id,
            provider: .codex,
            accountEmail: email,
            windows: [
                QuotaWindow(
                    id: "codex-local",
                    title: "Local Activity (5h)",
                    usedPercent: min(Double(recentFiles) * 8.0, 100),
                    detail: "\(recentFiles) recent session(s)"
                )
            ],
            state: .localOnly(reason: "Live quota unavailable; showing local session activity."),
            sourceLabel: "Local Sessions"
        )
    }
}
