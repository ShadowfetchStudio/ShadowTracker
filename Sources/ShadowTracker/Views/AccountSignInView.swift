import AppKit
import ShadowTrackerCore
import SwiftUI

/// Native macOS Sign-In & Account Verification window using the user's default browser
/// (and optional isolated CLI browser-OAuth login when the provider CLI is installed).
struct AccountSignInView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let profile: AccountProfile
    let onVerified: (AccountProfile) -> Void
    let onClose: () -> Void

    @State private var hasOpenedBrowser: Bool = false
    @State private var isVerifying: Bool = false
    @State private var verificationResult: AccountVerificationResult? = nil
    @State private var statusNote: String? = nil
    @State private var showManualTokenField: Bool = false
    @State private var pastedTokenOrCookie: String = ""

    private var cliInstalledPath: String? {
        ProbeUtilities.findExecutable(named: profile.provider.cliBinaryName)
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
                    Text("Uses your default macOS browser for passkeys, 2FA, and saved logins.")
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
                // Step 1: Default Browser Sign-In
                VStack(alignment: .leading, spacing: 8) {
                    Text("1. SIGN IN WITH DEFAULT BROWSER")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .tracking(0.4)

                    HStack(spacing: 8) {
                        Button {
                            openInDefaultBrowser()
                        } label: {
                            Label("Open \(profile.provider.displayName) in Browser", systemImage: "safari")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                        if cliInstalledPath != nil {
                            Button {
                                launchIsolatedCLILogin()
                            } label: {
                                Label("CLI Browser OAuth", systemImage: "terminal")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                            .help("Opens your default browser via `\(profile.provider.cliLoginCommand)` in an isolated folder for this account")
                        }
                    }

                    Text(browserStepHint)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.04))
                )

                // Optional token/session paste for browser-only setups
                DisclosureGroup("Connect using browser token or session cookie (optional)", isExpanded: $showManualTokenField) {
                    VStack(alignment: .leading, spacing: 8) {
                        SecureField("Paste OAuth access token or Cookie header", text: $pastedTokenOrCookie)
                            .textFieldStyle(.roundedBorder)
                        Text("Stored exclusively in your local macOS Keychain for \(profile.label).")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 6)
                }
                .font(.system(size: 11.5, weight: .medium))

                // Step 2: Verify Account
                VStack(alignment: .leading, spacing: 8) {
                    Text("2. VERIFY ACCOUNT")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .tracking(0.4)

                    Button {
                        Task { await verifyAccountNow() }
                    } label: {
                        HStack(spacing: 6) {
                            if isVerifying {
                                ProgressView().controlSize(.small)
                                Text("Verifying \(profile.label)…")
                            } else {
                                Image(systemName: "checkmark.shield.fill")
                                Text("Verify Account Now")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .disabled(isVerifying)
                }

                // Live Verification Result Banner
                if let result = verificationResult {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: result.isVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.isVerified ? "Account Verified" : "Verification Incomplete")
                                .font(.system(size: 12, weight: .semibold))
                            Text(result.summary)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill((result.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange)).opacity(0.12))
                    )
                } else if let statusNote {
                    HStack(spacing: 7) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(Color(nsColor: .systemBlue))
                        Text(statusNote)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(20)

            Spacer(minLength: 0)
            Divider()

            HStack {
                if hasOpenedBrowser {
                    Label("Browser opened", systemImage: "checkmark.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(verificationResult?.isVerified == true ? "Done" : "Close", action: onClose)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 490, height: 470)
    }

    private var browserStepHint: String {
        if cliInstalledPath != nil {
            return "Tip: Click \"CLI Browser OAuth\" to sign in via your default browser into an isolated folder for this account, or open \(profile.provider.signInURL.host ?? "the web app") directly."
        }
        return "Opens \(profile.provider.signInURL.absoluteString) in your default browser. After signing in, click Verify Account Now."
    }

    // MARK: - Actions

    private func openInDefaultBrowser() {
        NSWorkspace.shared.open(profile.provider.signInURL)
        hasOpenedBrowser = true
        statusNote = "Opened \(profile.provider.displayName) in your default browser. Finish signing in, then click Verify Account Now."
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
        hasOpenedBrowser = true
        statusNote = "Launched \(profile.provider.cliLoginCommand) for isolated profile \(targetDir). Complete sign-in in your default browser, then click Verify Account Now."
    }

    @MainActor
    private func verifyAccountNow() async {
        isVerifying = true
        defer { isVerifying = false }

        var targetProfile = engine.profiles.first(where: { $0.id == profile.id }) ?? profile
        let trimmedInput = pastedTokenOrCookie.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmedInput.isEmpty {
            let keychainKey = WebSessionPayload.keychainAccount(for: targetProfile.id)
            let isCookieLike = trimmedInput.contains("=") && trimmedInput.contains(";")
            let payload = WebSessionPayload(
                accessToken: isCookieLike ? nil : trimmedInput,
                cookieHeader: isCookieLike ? trimmedInput : nil,
                email: targetProfile.accountIdentifier
            )
            payload.save(for: targetProfile.id)
            targetProfile.authSource = .webSession(keychainAccount: keychainKey)
        }

        if engine.profiles.contains(where: { $0.id == targetProfile.id }) {
            engine.updateProfile(targetProfile)
        } else {
            engine.addProfile(targetProfile)
        }

        let result = await engine.verifyAccount(targetProfile)
        verificationResult = result
        if result.isVerified {
            onVerified(targetProfile)
        }
    }
}
