import AppKit
import ShadowTrackerCore
import SwiftUI
import WebKit

/// Native macOS in-app Sign-In & Account Verification window.
/// Each AccountProfile gets its own isolated WKWebsiteDataStore (keyed by profile.id)
/// so multiple accounts for the same provider (e.g. 2 work Codex + 1 personal Codex)
/// never collide or overwrite each other's sessions.
struct AccountSignInView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let profile: AccountProfile
    let onVerified: (AccountProfile) -> Void
    let onClose: () -> Void

    @State private var webViewRef: WKWebView? = nil
    @State private var currentURLString: String
    @State private var isLoadingPage: Bool = true
    @State private var isVerifying: Bool = false
    @State private var verificationResult: AccountVerificationResult? = nil
    @State private var statusMessage: String? = nil

    private var cliInstalledPath: String? {
        ProbeUtilities.findExecutable(named: profile.provider.cliBinaryName)
    }

    init(
        engine: UsageMonitorEngine,
        profile: AccountProfile,
        onVerified: @escaping (AccountProfile) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.engine = engine
        self.profile = profile
        self.onVerified = onVerified
        self.onClose = onClose
        _currentURLString = State(initialValue: profile.provider.signInURL.absoluteString)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Apple-style Sign-In Toolbar
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(ProviderTheme.accentColor(for: profile.provider).opacity(0.15))
                        .frame(width: 30, height: 30)
                    Image(systemName: profile.provider.symbolName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ProviderTheme.accentColor(for: profile.provider))
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("Sign In · \(profile.label)")
                        .font(.system(size: 13.5, weight: .semibold))
                    Text("Isolated browser session for this account only · \(currentURLString)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                if cliInstalledPath != nil {
                    Button {
                        launchIsolatedCLILogin()
                    } label: {
                        Label("Sign In via CLI", systemImage: "terminal")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .controlSize(.small)
                    .help("Launch \(profile.provider.cliLoginCommand) in Terminal with an isolated profile folder")
                }

                Button {
                    webViewRef?.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .controlSize(.small)
                .help("Reload Sign-In Page")

                Button {
                    Task { await captureAndVerifyWebSession() }
                } label: {
                    if isVerifying {
                        HStack(spacing: 5) {
                            ProgressView().controlSize(.mini)
                            Text("Verifying…")
                        }
                    } else {
                        Label("Verify & Connect", systemImage: "checkmark.shield.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(isVerifying)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            // Status / Verification Banner
            if let result = verificationResult {
                HStack(spacing: 8) {
                    Image(systemName: result.isVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                    Text(result.summary)
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    if result.isVerified {
                        Button("Done") { onClose() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    (result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                        .opacity(0.12)
                )
                Divider()
            } else if let statusMessage {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(Color(nsColor: .systemBlue))
                    Text(statusMessage)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.primary.opacity(0.04))
                Divider()
            }

            // Isolated Embedded WebView
            ZStack(alignment: .top) {
                IsolatedAccountWebView(
                    accountID: profile.id,
                    initialURL: profile.provider.signInURL,
                    onWebViewReady: { webViewRef = $0 },
                    onURLChange: { url in currentURLString = url.absoluteString },
                    onLoadingChange: { loading in isLoadingPage = loading }
                )

                if isLoadingPage {
                    ProgressView()
                        .progressViewStyle(.linear)
                        .tint(ProviderTheme.accentColor(for: profile.provider))
                }
            }

            Divider()

            // Bottom Help Bar
            HStack {
                Text("1. Sign in to \(profile.provider.displayName) above.  2. Click \"Verify & Connect\" to confirm your account.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Close", action: onClose)
                    .controlSize(.small)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .frame(minWidth: 680, idealWidth: 780, minHeight: 560, idealHeight: 660)
    }

    // MARK: - Capture & Verify

    @MainActor
    private func captureAndVerifyWebSession() async {
        guard let webView = webViewRef else { return }
        isVerifying = true
        defer { isVerifying = false }

        let store = webView.configuration.websiteDataStore.httpCookieStore
        let allCookies = await store.allCookies()

        let relevantCookies = allCookies.filter { cookie in
            let domain = cookie.domain.lowercased()
            switch profile.provider {
            case .codex: return domain.contains("chatgpt.com") || domain.contains("openai.com")
            case .claude: return domain.contains("claude.ai") || domain.contains("anthropic.com")
            case .antigravity: return domain.contains("google.com") || domain.contains("googleapis.com")
            case .grok: return domain.contains("grok.com") || domain.contains("x.ai")
            case .muse: return domain.contains("meta.ai") || domain.contains("facebook.com") || domain.contains("meta.com")
            }
        }

        let cookieHeader = relevantCookies
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "; ")

        guard !cookieHeader.isEmpty else {
            verificationResult = AccountVerificationResult(
                isVerified: false,
                email: nil,
                planName: nil,
                summary: "No active \(profile.provider.displayName) session detected yet. Complete sign-in above, then click Verify & Connect.",
                snapshot: UsageSnapshot(accountID: profile.id, provider: profile.provider, state: .authRequired(message: "Not signed in"))
            )
            return
        }

        // Provider-specific session token & identity verification
        var payload = WebSessionPayload(cookieHeader: cookieHeader)

        switch profile.provider {
        case .codex:
            if let sessionInfo = await fetchChatGPTSession(cookieHeader: cookieHeader) {
                payload.accessToken = sessionInfo.accessToken
                payload.email = sessionInfo.email
                payload.planName = sessionInfo.plan
                payload.organizationID = sessionInfo.accountID
            } else {
                verificationResult = AccountVerificationResult(
                    isVerified: false,
                    email: nil,
                    planName: nil,
                    summary: "Not signed in to ChatGPT yet. Please complete login above and try Verify & Connect again.",
                    snapshot: UsageSnapshot(accountID: profile.id, provider: .codex, state: .authRequired(message: "Sign in required"))
                )
                return
            }

        case .claude:
            if let orgInfo = await fetchClaudeOrganization(cookieHeader: cookieHeader) {
                payload.organizationID = orgInfo.uuid
                payload.planName = orgInfo.tier
                payload.email = orgInfo.email
            } else {
                verificationResult = AccountVerificationResult(
                    isVerified: false,
                    email: nil,
                    planName: nil,
                    summary: "Not signed in to Claude yet. Please finish signing in above, then click Verify & Connect.",
                    snapshot: UsageSnapshot(accountID: profile.id, provider: .claude, state: .authRequired(message: "Sign in required"))
                )
                return
            }

        case .grok:
            let hasSession = relevantCookies.contains {
                let n = $0.name.lowercased()
                return n == "sso" || n == "sso-rw" || n.contains("session") || n.contains("auth")
            }
            if !hasSession {
                verificationResult = AccountVerificationResult(
                    isVerified: false,
                    email: nil,
                    planName: nil,
                    summary: "No signed-in Grok session cookie found yet. Finish logging in above and try again.",
                    snapshot: UsageSnapshot(accountID: profile.id, provider: .grok, state: .authRequired(message: "Sign in required"))
                )
                return
            }

        case .muse, .antigravity:
            break
        }

        // Persist verified session securely in macOS Keychain for this account
        let keychainKey = WebSessionPayload.keychainAccount(for: profile.id)
        payload.save(for: profile.id)

        var updated = profile
        updated.authSource = .webSession(keychainAccount: keychainKey)
        if let email = payload.email, !email.isEmpty {
            updated.accountIdentifier = email
        }

        // Save profile (update if existing, add if brand new) and run live probe verification
        if engine.profiles.contains(where: { $0.id == updated.id }) {
            engine.updateProfile(updated)
        } else {
            engine.addProfile(updated)
        }

        let result = await engine.verifyAccount(updated)
        verificationResult = result
        if result.isVerified {
            onVerified(updated)
        }
    }

    private func fetchChatGPTSession(cookieHeader: String) async -> (accessToken: String, email: String?, plan: String?, accountID: String?)? {
        guard let url = URL(string: "https://chatgpt.com/api/auth/session") else { return nil }
        var req = URLRequest(url: url)
        req.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko)", forHTTPHeaderField: "User-Agent")

        guard let (data, resp) = try? await ProbeUtilities.session.data(for: req),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let accessToken = json["accessToken"] as? String, !accessToken.isEmpty else {
            return nil
        }
        let user = json["user"] as? [String: Any]
        let email = user?["email"] as? String
        let account = json["account"] as? [String: Any]
        let plan = (account?["planType"] as? String)?.capitalized
        let accountID = account?["id"] as? String
        return (accessToken, email, plan, accountID)
    }

    private func fetchClaudeOrganization(cookieHeader: String) async -> (uuid: String, tier: String?, email: String?)? {
        guard let url = URL(string: "https://claude.ai/api/organizations") else { return nil }
        var req = URLRequest(url: url)
        req.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        guard let (data, resp) = try? await ProbeUtilities.session.data(for: req),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let first = arr.first,
              let uuid = first["uuid"] as? String else {
            return nil
        }
        let tier = first["rate_limit_tier"] as? String
        let name = first["name"] as? String
        return (uuid, tier, name)
    }

    // MARK: - CLI-Assisted Isolated Profile Login

    private func launchIsolatedCLILogin() {
        let slug = profile.label
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        let targetDir: String
        switch profile.authSource {
        case .customDirectory(let path) where !path.isEmpty:
            targetDir = ProbeUtilities.expandPath(path)
        default:
            let base = profile.provider.defaultConfigDirectory
            targetDir = slug.isEmpty ? base : "\(base)-\(slug)"
        }

        try? FileManager.default.createDirectory(atPath: targetDir, withIntermediateDirectories: true)

        let envVar = profile.provider.cliHomeEnvVar
        let cmd = "\(envVar)=\"\(targetDir)\" \(profile.provider.cliLoginCommand)"
        let script = """
        tell application "Terminal"
            activate
            do script "\(cmd.replacingOccurrences(of: "\"", with: "\\\""))"
        end tell
        """
        if let appleScript = NSAppleScript(source: script) {
            var err: NSDictionary?
            appleScript.executeAndReturnError(&err)
        }

        var updated = profile
        updated.authSource = .customDirectory(path: targetDir)
        if engine.profiles.contains(where: { $0.id == updated.id }) {
            engine.updateProfile(updated)
        } else {
            engine.addProfile(updated)
        }
        statusMessage = "Opened Terminal for isolated CLI login (\(targetDir)). After login completes, click Verify & Connect or Refresh."
    }
}

/// NSViewRepresentable hosting a WKWebView backed by a per-account persistent WKWebsiteDataStore.
private struct IsolatedAccountWebView: NSViewRepresentable {
    let accountID: UUID
    let initialURL: URL
    let onWebViewReady: (WKWebView) -> Void
    let onURLChange: (URL) -> Void
    let onLoadingChange: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onURLChange: onURLChange, onLoadingChange: onLoadingChange)
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore(forIdentifier: accountID)
        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        webView.load(URLRequest(url: initialURL))

        DispatchQueue.main.async {
            onWebViewReady(webView)
        }
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let onURLChange: (URL) -> Void
        let onLoadingChange: (Bool) -> Void

        init(onURLChange: @escaping (URL) -> Void, onLoadingChange: @escaping (Bool) -> Void) {
            self.onURLChange = onURLChange
            self.onLoadingChange = onLoadingChange
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            onLoadingChange(true)
            if let url = webView.url { onURLChange(url) }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onLoadingChange(false)
            if let url = webView.url { onURLChange(url) }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            onLoadingChange(false)
        }

        // Handle OAuth popups (e.g. "Continue with Google / Apple") inline in the same isolated webview
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
