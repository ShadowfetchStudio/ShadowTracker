import Foundation

/// Live progress states emitted during default-browser OAuth 2.0 sign-in.
public enum OAuthLoginStep: Sendable, Equatable {
    case openingBrowser(url: URL)
    case waitingForDeviceApproval(userCode: String, verificationURL: URL, openURL: URL)
    case exchangingToken
    case verifyingAccount
}

public enum OAuthFlowError: LocalizedError, Sendable {
    case unsupported(String)
    case invalidResponse(String)
    case requestFailed(Int)
    case denied(String)
    case expired
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .unsupported(let msg): return msg
        case .invalidResponse(let msg): return msg
        case .requestFailed(429): return "Too many sign-in attempts. Wait a few minutes before trying again."
        case .requestFailed(let code): return "The provider could not complete sign-in (HTTP \(code)). Please try again."
        case .denied(let msg): return msg
        case .expired: return "Sign-in code expired before approval. Please try again."
        case .cancelled: return "Sign-in was cancelled."
        }
    }
}

/// Implements real OAuth 2.0 PKCE (loopback callback) and RFC 8628 Device Authorization flows
/// in the user's default macOS browser for Codex, Grok, and Muse — plus automatic token renewal.
public enum OAuthManager {
    // Public OAuth client configurations matching official CLIs
    public enum Client {
        // OpenAI Codex CLI public OAuth client
        public static let codexClientID = "app_EMoamEEZ73f0CkXaXp7hrann"
        public static let codexAuthorizeURL = URL(string: "https://auth.openai.com/oauth/authorize")!
        public static let codexTokenURL = URL(string: "https://auth.openai.com/oauth/token")!
        public static let codexDeviceStartURL = URL(string: "https://auth.openai.com/api/accounts/deviceauth/usercode")!
        public static let codexDeviceTokenURL = URL(string: "https://auth.openai.com/api/accounts/deviceauth/token")!
        public static let codexDeviceVerifyURL = URL(string: "https://auth.openai.com/codex/device")!
        public static let codexScopes = "openid profile email offline_access"

        // xAI Grok CLI public OAuth client (RFC 8628 device flow)
        public static let grokClientID = "b1a00492-073a-47ea-816f-4c329264a828"
        public static let grokDeviceStartURL = URL(string: "https://auth.x.ai/oauth2/device/code")!
        public static let grokTokenURL = URL(string: "https://auth.x.ai/oauth2/token")!
        public static let grokScopes = "openid email offline_access grok-cli:access"

        // Meta Muse Code public OAuth client (RFC 8628 device flow)
        public static let museClientID = "1031625952748946"
        public static let museDeviceStartURL = URL(string: "https://auth.meta.com/oidc/device/authorization/")!
        public static let museTokenURL = URL(string: "https://auth.meta.com/oidc/device/token/")!
    }

    // MARK: - Sign In Dispatch

    public static func signIn(
        provider: ProviderKind,
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        try Task.checkCancellation()
        var payload: WebSessionPayload
        switch provider {
        case .codex:
            payload = try await signInCodex(onStep: onStep)
        case .claude:
            throw OAuthFlowError.unsupported("Choose the folder with the Claude Code status line export instead.")
        case .grok:
            payload = try await signInGrok(onStep: onStep)
        case .muse:
            payload = try await signInMuse(onStep: onStep)
        case .antigravity:
            throw OAuthFlowError.unsupported("Antigravity uses `agy login` or your Antigravity Cockpit credentials.json. Choose a local account or scan for profiles.")
        }
        try Task.checkCancellation()
        payload.provider = provider
        return payload
    }

    // MARK: - Codex (OpenAI PKCE Loopback + Device Code Fallback)

    static func signInCodex(
        makeProof: () throws -> PKCE = PKCE.generate,
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        // Prepare the proof before starting the listener or requesting a device code.
        let pkce = try makeProof()
        let state = UUID().uuidString

        if let server = try? await LoopbackCallbackServer.start(expectedState: state, preferredPort: 1455, path: "/auth/callback") {
            defer { server.cancel() }
            try Task.checkCancellation()
            var comps = URLComponents(url: Client.codexAuthorizeURL, resolvingAgainstBaseURL: false)!
            comps.queryItems = [
                URLQueryItem(name: "response_type", value: "code"),
                URLQueryItem(name: "client_id", value: Client.codexClientID),
                URLQueryItem(name: "redirect_uri", value: server.redirectURI),
                URLQueryItem(name: "scope", value: Client.codexScopes),
                URLQueryItem(name: "code_challenge", value: pkce.challenge),
                URLQueryItem(name: "code_challenge_method", value: "S256"),
                URLQueryItem(name: "state", value: state),
                URLQueryItem(name: "id_token_add_organizations", value: "true"),
                URLQueryItem(name: "codex_cli_simplified_flow", value: "true"),
                URLQueryItem(name: "originator", value: "pi"),
            ]
            guard let authURL = comps.url else {
                server.cancel()
                throw OAuthFlowError.invalidResponse("Failed to construct OpenAI authorize URL.")
            }
            try Task.checkCancellation()
            await onStep(.openingBrowser(url: authURL))
            let code = try await server.waitForCode()
            try Task.checkCancellation()
            await onStep(.exchangingToken)
            try Task.checkCancellation()
            return try await exchangeCodexCode(code: code, verifier: pkce.verifier, redirectURI: server.redirectURI)
        }

        // Fallback if port 1455 is busy: OpenAI Device Code flow
        try Task.checkCancellation()
        return try await signInCodexDeviceFlow(onStep: onStep)
    }

    private static func signInCodexDeviceFlow(
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        let startData = try await postJSON(url: Client.codexDeviceStartURL, body: ["client_id": Client.codexClientID])
        guard let startJSON = try? JSONSerialization.jsonObject(with: startData) as? [String: Any],
              let deviceAuthID = startJSON["device_auth_id"] as? String,
              let userCode = startJSON["user_code"] as? String else {
            throw OAuthFlowError.invalidResponse("Unexpected response starting OpenAI device sign-in.")
        }
        let interval = try pollingInterval(startJSON["interval"])
        try Task.checkCancellation()
        await onStep(.waitingForDeviceApproval(
            userCode: userCode,
            verificationURL: Client.codexDeviceVerifyURL,
            openURL: Client.codexDeviceVerifyURL
        ))

        let deadline = Date().addingTimeInterval(600)
        while Date() < deadline {
            try Task.checkCancellation()
            guard deadline.timeIntervalSinceNow >= interval else { throw OAuthFlowError.expired }
            try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            guard Date() < deadline else { throw OAuthFlowError.expired }

            var req = URLRequest(url: Client.codexDeviceTokenURL)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "device_auth_id": deviceAuthID,
                "user_code": userCode,
            ])

            let (data, resp) = try await ProbeUtilities.session.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw OAuthFlowError.invalidResponse("Invalid HTTP response.") }
            if (200...299).contains(http.statusCode),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let authCode = json["authorization_code"] as? String,
               let verifier = json["code_verifier"] as? String {
                try Task.checkCancellation()
                await onStep(.exchangingToken)
                try Task.checkCancellation()
                return try await exchangeCodexCode(
                    code: authCode,
                    verifier: verifier,
                    redirectURI: "https://auth.openai.com/deviceauth/callback"
                )
            }
            if http.statusCode == 403 || http.statusCode == 404 {
                continue // still waiting for user approval
            }
            throw OAuthFlowError.requestFailed(http.statusCode)
        }
        throw OAuthFlowError.expired
    }

    private static func exchangeCodexCode(code: String, verifier: String, redirectURI: String) async throws -> WebSessionPayload {
        let data = try await postForm(url: Client.codexTokenURL, fields: [
            ("grant_type", "authorization_code"),
            ("client_id", Client.codexClientID),
            ("code", code),
            ("redirect_uri", redirectURI),
            ("code_verifier", verifier),
        ])
        return try decodeTokenPayload(data: data)
    }

    // MARK: - Grok (xAI RFC 8628 Device Grant)

    private static func signInGrok(
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        try await runRFC8628DeviceFlow(
            startURL: Client.grokDeviceStartURL,
            tokenURL: Client.grokTokenURL,
            clientID: Client.grokClientID,
            scope: Client.grokScopes,
            onStep: onStep
        )
    }

    // MARK: - Muse (Meta RFC 8628 Device Grant)

    private static func signInMuse(
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        try await runRFC8628DeviceFlow(
            startURL: Client.museDeviceStartURL,
            tokenURL: Client.museTokenURL,
            clientID: Client.museClientID,
            scope: nil,
            onStep: onStep
        )
    }

    // MARK: - Standard RFC 8628 Device Authorization Flow

    private static func runRFC8628DeviceFlow(
        startURL: URL,
        tokenURL: URL,
        clientID: String,
        scope: String?,
        onStep: @escaping @Sendable (OAuthLoginStep) async -> Void
    ) async throws -> WebSessionPayload {
        var startFields: [(String, String)] = [("client_id", clientID)]
        if let scope, !scope.isEmpty {
            startFields.append(("scope", scope))
        }

        let startData = try await postForm(url: startURL, fields: startFields)
        guard let startJSON = try? JSONSerialization.jsonObject(with: startData) as? [String: Any],
              let deviceCode = startJSON["device_code"] as? String,
              let userCode = startJSON["user_code"] as? String,
              let verifyString = (startJSON["verification_uri"] as? String) ?? (startJSON["verification_url"] as? String),
              let verifyURL = browserURL(verifyString) else {
            throw OAuthFlowError.invalidResponse("Unexpected response starting device sign-in.")
        }

        let completeString = (startJSON["verification_uri_complete"] as? String)
            ?? (startJSON["verification_url_complete"] as? String)
        let openURL: URL
        if let complete = completeString.flatMap(browserURL), complete.host == verifyURL.host {
            openURL = complete
        } else {
            openURL = verifyURL
        }
        let interval = try pollingInterval(startJSON["interval"])
        let expiresIn = ProbeUtilities.doubleValue(startJSON["expires_in"]) ?? 600.0
        let deadline = Date().addingTimeInterval(min(expiresIn, 600.0))

        try Task.checkCancellation()
        await onStep(.waitingForDeviceApproval(
            userCode: userCode,
            verificationURL: verifyURL,
            openURL: openURL
        ))

        let data = try await pollDeviceApproval(interval: interval, deadline: deadline) {
            try await postFormRaw(url: tokenURL, fields: [
                ("grant_type", "urn:ietf:params:oauth:grant-type:device_code"),
                ("device_code", deviceCode),
                ("client_id", clientID),
            ])
        }
        try Task.checkCancellation()
        await onStep(.exchangingToken)
        try Task.checkCancellation()
        return try decodeTokenPayload(data: data)
    }

    /// Clock and request injection keep retry and cancellation tests offline and deterministic.
    static func pollDeviceApproval(
        interval initialInterval: TimeInterval,
        deadline: Date,
        now: @Sendable () -> Date = { Date() },
        wait: @Sendable (TimeInterval) async throws -> Void = { try await Task.sleep(nanoseconds: UInt64($0 * 1_000_000_000)) },
        request: @Sendable () async throws -> (Data, Int)
    ) async throws -> Data {
        var interval = initialInterval
        while now() < deadline {
            try Task.checkCancellation()
            guard interval > 0, interval < deadline.timeIntervalSince(now()) else { throw OAuthFlowError.expired }
            try await wait(interval)
            try Task.checkCancellation()
            guard now() < deadline else { throw OAuthFlowError.expired }
            let (data, httpStatus) = try await request()
            try Task.checkCancellation()
            guard now() < deadline else { throw OAuthFlowError.expired }
            if (200...299).contains(httpStatus) { return data }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = json["error"] as? String {
                switch err {
                case "authorization_pending":
                    continue
                case "slow_down":
                    // RFC 8628 §3.5 increases this and all later polling intervals by five seconds.
                    interval += 5.0
                    continue
                case "expired_token":
                    throw OAuthFlowError.expired
                case "access_denied":
                    throw OAuthFlowError.denied("Sign-in was denied in the browser.")
                default:
                    throw OAuthFlowError.requestFailed(httpStatus)
                }
            }
            throw OAuthFlowError.requestFailed(httpStatus)
        }

        throw OAuthFlowError.expired
    }

    static func browserURL(_ raw: String) -> URL? {
        guard let url = URL(string: raw), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil else { return nil }
        return url
    }

    private static func pollingInterval(_ value: Any?) throws -> TimeInterval {
        let interval = max(3.0, ProbeUtilities.doubleValue(value) ?? 5.0)
        guard interval <= 600 else { throw OAuthFlowError.expired }
        return interval
    }

    // MARK: - Automatic OAuth Token Refresh

    /// Returns the original payload if renewal fails. Only a persisted renewal replaces it.
    public static func refreshIfNeeded(
        provider: ProviderKind,
        payload: WebSessionPayload,
        profileID: UUID
    ) async -> WebSessionPayload {
        await refreshIfNeeded(provider: provider, payload: payload,
                              keychainAccount: WebSessionPayload.keychainAccount(for: profileID)) ?? payload
    }

    static func refreshIfNeeded(
        provider: ProviderKind,
        payload: WebSessionPayload,
        keychainAccount: String,
        writes: KeychainHelper.Writes = .system,
        exchange: (URL, [(String, String)]) async throws -> Data = postForm(url:fields:)
    ) async -> WebSessionPayload? {
        guard !Task.isCancelled else { return nil }
        guard provider != .claude, ProbeCredentials.draft == nil, !keychainAccount.isEmpty,
              payload.provider == nil || payload.provider == provider else { return payload }
        // Only refresh if expiring within 2 minutes and a refresh token is present.
        guard let refreshToken = payload.refreshToken, !refreshToken.isEmpty else {
            return payload
        }
        if let expiresAt = payload.expiresAt, expiresAt.timeIntervalSinceNow > 120 {
            return payload
        }

        let tokenURL: URL
        let clientID: String
        switch provider {
        case .codex:
            tokenURL = Client.codexTokenURL
            clientID = Client.codexClientID
        case .grok:
            tokenURL = Client.grokTokenURL
            clientID = Client.grokClientID
        case .claude, .muse, .antigravity:
            return payload
        }

        do {
            let data = try await exchange(tokenURL, [
                ("grant_type", "refresh_token"),
                ("client_id", clientID),
                ("refresh_token", refreshToken),
            ])
            var refreshed = try decodeTokenPayload(data: data)
            refreshed.refreshToken = refreshed.refreshToken ?? refreshToken
            refreshed.email = refreshed.email ?? payload.email
            refreshed.organizationID = refreshed.organizationID ?? payload.organizationID
            refreshed.planName = refreshed.planName ?? payload.planName
            refreshed.provider = provider
            try Task.checkCancellation()
            // A failed compare or write may mean this account was replaced or removed
            // while the request was pending. Neither session can be used by the probe.
            guard let json = refreshed.encoded(),
                  KeychainHelper.updateSession(json, accountKey: keychainAccount, replacing: payload, using: writes),
                  !Task.isCancelled else { return nil }
            return refreshed
        } catch {
            return Task.isCancelled ? nil : payload
        }
    }

    // MARK: - HTTP & Token Helpers

    static func decodeTokenPayload(data: Data) throws -> WebSessionPayload {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let accessToken = json["access_token"] as? String, !accessToken.isEmpty else {
            throw OAuthFlowError.invalidResponse("The provider returned an incomplete session. Try signing in again.")
        }

        let refreshToken = json["refresh_token"] as? String
        let expiresIn = ProbeUtilities.doubleValue(json["expires_in"])
        let idToken = json["id_token"] as? String
        let claims = ProbeUtilities.decodeJWTPayload(idToken ?? accessToken)
        let email = (claims?["email"] as? String)
            ?? ((claims?["https://api.openai.com/profile"] as? [String: Any])?["email"] as? String)
        let orgID = (json["org_id"] as? String)
            ?? ((claims?["https://api.openai.com/auth"] as? [String: Any])?["chatgpt_account_id"] as? String)

        return WebSessionPayload(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: expiresIn.map { Date().addingTimeInterval($0) },
            cookieHeader: nil,
            email: email,
            organizationID: orgID
        )
    }

    private static func postJSON(url: URL, body: [String: Any]) async throws -> Data {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await ProbeUtilities.session.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw OAuthFlowError.invalidResponse("Invalid HTTP response.")
        }
        guard (200...299).contains(http.statusCode) else {
            throw OAuthFlowError.requestFailed(http.statusCode)
        }
        return data
    }

    private static func postForm(url: URL, fields: [(String, String)]) async throws -> Data {
        let (data, status) = try await postFormRaw(url: url, fields: fields)
        guard (200...299).contains(status) else {
            throw OAuthFlowError.requestFailed(status)
        }
        return data
    }

    private static func postFormRaw(url: URL, fields: [(String, String)]) async throws -> (Data, Int) {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let encoded = fields.map { key, value in
            "\(formEncode(key))=\(formEncode(value))"
        }.joined(separator: "&")
        req.httpBody = Data(encoded.utf8)

        let (data, resp) = try await ProbeUtilities.session.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw OAuthFlowError.invalidResponse("Invalid HTTP response.")
        }
        return (data, http.statusCode)
    }

    private static func formEncode(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}
