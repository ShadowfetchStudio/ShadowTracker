import AppKit
import ShadowTrackerCore
import SwiftUI

/// Native macOS OAuth 2.0 Sign-In & Verification window using the user's default browser:
/// - Codex & Claude: Real OAuth 2.0 PKCE + localhost loopback callback (opens default browser & auto-completes)
/// - Grok & Muse: Real RFC 8628 Device Authorization Grant (shows user code, opens default browser & auto-polls)
/// - Antigravity: CLI Browser OAuth (`agy login`) or local Cockpit / Keychain verification
struct AccountSignInView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let profile: AccountProfile
    let onVerified: (AccountProfile) -> Void
    let onClose: () -> Void

    @State private var signInTask: Task<Void, Never>? = nil
    @State private var activeStep: OAuthLoginStep? = nil
    @State private var isWorking: Bool = false
    @State private var errorMessage: String? = nil
    @State private var verificationResult: AccountVerificationResult? = nil
    @State private var copiedCode: Bool = false

    private var cliInstalledPath: String? {
        ProbeUtilities.findExecutable(named: profile.provider.cliBinaryName)
    }

    private var supportsDirectOAuth: Bool {
        profile.provider != .antigravity
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(ProviderTheme.accentColor(for: profile.provider).opacity(0.15))
                        .frame(width: 38, height: 38)
                    Image(systemName: profile.provider.symbolName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(ProviderTheme.accentColor(for: profile.provider))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Sign In · \(profile.label)")
                        .font(.system(size: 15, weight: .semibold))
                    Text(providerFlowDescription)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 14)

            Divider()

            VStack(alignment: .leading, spacing: 14) {
                // Primary OAuth Action Card
                VStack(alignment: .leading, spacing: 10) {
                    if supportsDirectOAuth {
                        Button {
                            startOAuthSignIn()
                        } label: {
                            HStack(spacing: 7) {
                                if isWorking {
                                    ProgressView().controlSize(.small)
                                    Text(workingButtonTitle)
                                } else {
                                    Image(systemName: "safari.fill")
                                    Text("Sign In to \(profile.provider.displayName) in Browser")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(isWorking)
                    } else {
                        Text("Antigravity authenticates via the `agy` CLI or `~/.antigravity_cockpit/credentials.json`.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }

                    if cliInstalledPath != nil {
                        Button {
                            launchIsolatedCLILogin()
                        } label: {
                            Label("Or Sign In via \(profile.provider.cliBinaryName) CLI", systemImage: "terminal")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        .disabled(isWorking)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.primary.opacity(0.04))
                )

                // Live OAuth Progress (Device Code or Waiting for Browser Callback)
                if let activeStep, isWorking {
                    activeStepCard(activeStep)
                }

                // Error Banner
                if let errorMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color(nsColor: .systemRed))
                        Text(errorMessage)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    .padding(11)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color(nsColor: .systemRed).opacity(0.11))
                    )
                }

                // Verified Banner
                if let result = verificationResult {
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: result.isVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.isVerified ? "Account Verified & Connected" : "Signed In, Verification Pending")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text(result.summary)
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill((result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange)).opacity(0.12))
                    )
                }
            }
            .padding(20)

            Spacer(minLength: 0)
            Divider()

            HStack {
                if isWorking {
                    Button("Cancel Sign-In") {
                        cancelSignIn()
                    }
                } else {
                    Button {
                        Task { await verifyExistingAccount() }
                    } label: {
                        Label("Re-Verify", systemImage: "checkmark.shield")
                    }
                }
                Spacer()
                Button(verificationResult?.isVerified == true ? "Done" : "Close") {
                    cancelSignIn()
                    onClose()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 490, height: 430)
        .onDisappear {
            cancelSignIn()
        }
    }

    private var providerFlowDescription: String {
        switch profile.provider {
        case .codex:
            return "OAuth 2.0 PKCE via your default browser · auto-verifies & refreshes"
        case .claude:
            return "OAuth 2.0 PKCE via your default browser · auto-verifies & refreshes"
        case .grok:
            return "xAI Device OAuth via your default browser · auto-verifies & refreshes"
        case .muse:
            return "Meta Device OAuth via your default browser · reads live Muse quotas"
        case .antigravity:
            return "Uses local Antigravity CLI / Cockpit credentials & macOS Keychain"
        }
    }

    private var workingButtonTitle: String {
        switch activeStep {
        case .openingBrowser: return "Waiting for Browser Approval…"
        case .waitingForDeviceApproval: return "Waiting for Device Approval…"
        case .exchangingToken: return "Exchanging OAuth Token…"
        case .verifyingAccount: return "Verifying Account…"
        case nil: return "Starting OAuth…"
        }
    }

    @ViewBuilder
    private func activeStepCard(_ step: OAuthLoginStep) -> some View {
        switch step {
        case .openingBrowser(let url):
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Complete sign-in in your default browser…")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                }
                Text("ShadowTracker is listening for the OAuth callback automatically. Once you approve in your browser, this window will verify your account right away.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button("Re-open Browser Link") {
                    NSWorkspace.shared.open(url)
                }
                .controlSize(.small)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .systemBlue).opacity(0.09))
            )

        case .waitingForDeviceApproval(let userCode, let verificationURL, let openURL):
            VStack(alignment: .leading, spacing: 10) {
                Text("Enter this code in your browser to verify \(profile.label):")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)

                HStack {
                    Text(userCode)
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .textSelection(.enabled)
                    Spacer()
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(userCode, forType: .string)
                        copiedCode = true
                    } label: {
                        Label(copiedCode ? "Copied" : "Copy Code", systemImage: copiedCode ? "checkmark" : "doc.on.doc")
                    }
                    .controlSize(.small)

                    Button("Open Browser") {
                        NSWorkspace.shared.open(openURL)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }

                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    Text("Waiting for approval at \(verificationURL.host ?? verificationURL.absoluteString)…")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(nsColor: .systemBlue).opacity(0.09))
            )

        case .exchangingToken, .verifyingAccount:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(step == .exchangingToken ? "Completing OAuth token exchange…" : "Verifying account & loading live quotas…")
                    .font(.system(size: 12, weight: .medium))
                Spacer()
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )
        }
    }

    // MARK: - OAuth Execution

    private func startOAuthSignIn() {
        cancelSignIn()
        errorMessage = nil
        verificationResult = nil
        copiedCode = false
        isWorking = true
        activeStep = nil

        let targetProfile = profile
        signInTask = Task {
            do {
                let payload = try await OAuthManager.signIn(provider: targetProfile.provider) { step in
                    await MainActor.run {
                        self.activeStep = step
                        switch step {
                        case .openingBrowser(let url):
                            NSWorkspace.shared.open(url)
                        case .waitingForDeviceApproval(let code, _, let openURL):
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(code, forType: .string)
                            self.copiedCode = true
                            NSWorkspace.shared.open(openURL)
                        case .exchangingToken, .verifyingAccount:
                            break
                        }
                    }
                }

                await MainActor.run {
                    self.activeStep = .verifyingAccount
                }

                let keychainKey = WebSessionPayload.keychainAccount(for: targetProfile.id)
                payload.save(for: targetProfile.id)

                var updated = targetProfile
                updated.authSource = .webSession(keychainAccount: keychainKey)
                if let email = payload.email, !email.isEmpty {
                    updated.accountIdentifier = email
                }

                await MainActor.run {
                    if self.engine.profiles.contains(where: { $0.id == updated.id }) {
                        self.engine.updateProfile(updated)
                    } else {
                        self.engine.addProfile(updated)
                    }
                }

                let result = await engine.verifyAccount(updated)
                await MainActor.run {
                    self.isWorking = false
                    self.activeStep = nil
                    self.verificationResult = result
                    if result.isVerified {
                        self.onVerified(updated)
                    }
                }
            } catch is CancellationError {
                await MainActor.run {
                    self.isWorking = false
                    self.activeStep = nil
                }
            } catch {
                await MainActor.run {
                    self.isWorking = false
                    self.activeStep = nil
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func cancelSignIn() {
        signInTask?.cancel()
        signInTask = nil
        isWorking = false
        activeStep = nil
    }

    private func verifyExistingAccount() async {
        errorMessage = nil
        isWorking = true
        activeStep = .verifyingAccount
        defer {
            isWorking = false
            activeStep = nil
        }
        let current = engine.profiles.first(where: { $0.id == profile.id }) ?? profile
        let result = await engine.verifyAccount(current)
        verificationResult = result
        if result.isVerified {
            onVerified(current)
        }
    }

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
    }
}
