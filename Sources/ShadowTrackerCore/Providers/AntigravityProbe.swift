import Foundation

/// Probes Google Antigravity (`agy`) shared Gemini & Claude+GPT quota pools.
public struct AntigravityProbe: ProviderProbe {
    public let kind: ProviderKind = .antigravity

    private static let endpoint = "https://daily-cloudcode-pa.googleapis.com/v1internal:fetchAvailableModels"
    private static let userAgent = "antigravity/1.15.8 darwin/arm64"

    private let defaultFile: String
    private let readSecret: @Sendable (String, String?) -> String?

    public init() {
        self.init(defaultFile: ProviderKind.antigravity.defaultConfigDirectory + "/credentials.json") {
            KeychainHelper.readSecret(service: $0, account: $1)
        }
    }

    init(defaultFile: String, readSecret: @escaping @Sendable (String, String?) -> String?) {
        self.defaultFile = defaultFile
        self.readSecret = readSecret
    }

    public func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
        guard let creds = await resolveCredentials(for: profile) else {
            return UsageSnapshot(
                accountID: profile.id,
                provider: .antigravity,
                state: .authRequired(message: "Choose an Antigravity account in your credentials file or reconnect its Keychain entry."),
                sourceLabel: "Not Connected"
            )
        }

        return await fetchAvailableModels(profile: profile, credentials: creds)
    }

    struct ResolvedCredentials {
        let accessToken: String
        let email: String?
        var selector: String?
    }

    /// Older caches put an ID-only match in accountEmail. IDs are case-sensitive
    /// and must never inherit another entry's quota just because the UUID matches.
    static func matchesSelector(_ snapshot: UsageSnapshot, for profile: AccountProfile) -> Bool {
        guard profile.provider == .antigravity else { return true }
        let key: String?
        switch profile.authSource {
        case .multiAccountFile(_, let selected): key = selected.isEmpty ? nil : selected
        case .customDirectory, .autoDetect, .cliProfile: key = nil
        default: return true
        }
        if snapshot.state != .ok, snapshot.windows.isEmpty, snapshot.credits == nil { return true }
        // Some older profiles store the email or opaque ID in the file selection alone.
        // If both are present, each must agree with the returned entry.
        for expected in [profile.accountIdentifier, key].compactMap({ $0 }) where !expected.isEmpty {
            if expected.contains("@") {
                guard snapshot.accountEmail?.caseInsensitiveCompare(expected) == .orderedSame else { return false }
            } else {
                guard (snapshot.accountSelector ?? snapshot.accountEmail) == expected else { return false }
            }
        }
        return true
    }

    private func resolveCredentials(for profile: AccountProfile) async -> ResolvedCredentials? {
        switch profile.authSource {
        case .autoDetect:
            if FileManager.default.fileExists(atPath: defaultFile) {
                return loadFromCockpitFile(path: defaultFile, accountKey: profile.accountIdentifier)
            }
            return defaultKeychainEntry(matching: profile.accountIdentifier)
        case .multiAccountFile(let path, let accountKey):
            let key = accountKey.isEmpty ? profile.accountIdentifier : accountKey
            return loadFromCockpitFile(path: ProbeUtilities.expandPath(path), accountKey: key)
        case .customDirectory(let path):
            let expanded = ProbeUtilities.expandPath(path)
            let filePath = expanded.hasSuffix(".json") ? expanded : "\(expanded)/credentials.json"
            return loadFromCockpitFile(path: filePath, accountKey: profile.accountIdentifier)
        case .keychain(let service, let account):
            return loadFromKeychain(service: service, account: account)
        case .manualToken:
            guard let token = ProbeCredentials.manualToken(for: profile) else { return nil }
            return ResolvedCredentials(accessToken: token, email: profile.accountIdentifier)
        case .webSession:
            guard let payload = await ProbeCredentials.webSession(for: profile),
                  let token = ProbeCredentials.bearer(payload.accessToken) else { return nil }
            return ResolvedCredentials(accessToken: token, email: payload.email)
        case .cliProfile(_, let environment):
            guard let dir = environment["ANTIGRAVITY_HOME"], !dir.isEmpty else {
                return defaultKeychainEntry(matching: profile.accountIdentifier)
            }
            return loadFromCockpitFile(path: ProbeUtilities.expandPath(dir) + "/credentials.json", accountKey: profile.accountIdentifier)
        }
    }

    private func loadFromCockpitFile(path: String, accountKey: String?) -> ResolvedCredentials? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
        return parseCockpit(data: data, accountKey: accountKey)
    }

    /// Never substitute another account when a selected identity disappeared.
    /// Unqualified imports are safe only when a single entry exists.
    func parseCockpit(data: Data, accountKey: String?) -> ResolvedCredentials? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let entries: [(key: String?, fields: [String: Any])]
        if let accounts = root["accounts"] as? [[String: Any]] {
            entries = accounts.map { ($0["id"] as? String, $0) }
        } else if extractToken(from: root) != nil {
            let key = (root["email"] as? String) ?? (root["id"] as? String) ?? "Default"
            entries = [(key, root)]
        } else {
            entries = root.compactMap { key, value in
                guard let fields = value as? [String: Any], extractToken(from: fields) != nil else { return nil }
                return (key, fields)
            }
        }
        let matches = entries.filter { entry in
            guard let accountKey else { return true }
            return [entry.key, entry.fields["id"] as? String, entry.fields["email"] as? String]
                .contains { value in
                    guard let value else { return false }
                    return value == accountKey || (value.contains("@") && value.caseInsensitiveCompare(accountKey) == .orderedSame)
                }
        }
        guard matches.count == 1, let match = matches.first, let token = extractToken(from: match.fields) else { return nil }
        // AccountConnection saves this selector for the next poll, including ID-only arrays.
        let email = (match.fields["email"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let selector = accountKey ?? match.key
        return ResolvedCredentials(accessToken: token, email: email?.isEmpty == false ? email : selector,
                                   selector: selector?.contains("@") == false ? selector : nil)
    }

    private func defaultKeychainEntry(matching identifier: String?) -> ResolvedCredentials? {
        guard let entry = loadFromKeychain(service: "gemini", account: "antigravity") else { return nil }
        if let identifier, entry.email?.caseInsensitiveCompare(identifier) != .orderedSame { return nil }
        return entry
    }

    private func loadFromKeychain(service: String, account: String?) -> ResolvedCredentials? {
        guard let raw = readSecret(service, account) else { return nil }
        if let data = raw.data(using: .utf8),
           let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let token = extractToken(from: dict) {
            return ResolvedCredentials(accessToken: token, email: dict["email"] as? String)
        }
        guard let token = ProbeCredentials.bearer(raw) else { return nil }
        return ResolvedCredentials(accessToken: token, email: nil)
    }

    private func extractToken(from dict: [String: Any]) -> String? {
        if let token = ProbeCredentials.bearer(dict["access_token"] as? String) { return token }
        if let token = ProbeCredentials.bearer(dict["accessToken"] as? String) { return token }
        if let nested = dict["token"] as? [String: Any] {
            return extractToken(from: nested)
        }
        return nil
    }

    private func fetchAvailableModels(profile: AccountProfile, credentials: ResolvedCredentials) async -> UsageSnapshot {
        let url = URL(string: Self.endpoint)!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(credentials.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = Data("{}".utf8)

        return await UsageRequest.fetch(request, profile: profile, source: "Antigravity Cloud") { data in
            var reading = Self.parseFetchAvailableModelsResponse(data: data, accountID: profile.id, email: credentials.email)
            reading?.accountSelector = credentials.selector
            return reading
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
                  let remainingFraction = ProbeUtilities.doubleValue(quotaInfo["remainingFraction"]),
                  (0...1).contains(remainingFraction) else {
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
            windows.append(QuotaWindow(
                id: "agy-gemini",
                title: "Gemini Pool",
                usedPercent: (1.0 - rem) * 100.0,
                resetsAt: geminiReset
            ))
        }
        if let rem = claudeGPTMinRemaining {
            windows.append(QuotaWindow(
                id: "agy-claude-gpt",
                title: "Claude + GPT Pool",
                usedPercent: (1.0 - rem) * 100.0,
                resetsAt: claudeGPTReset
            ))
        }

        guard !windows.isEmpty else { return nil }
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
}
