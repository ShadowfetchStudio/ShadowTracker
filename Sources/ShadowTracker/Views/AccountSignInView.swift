import AppKit
import ShadowTrackerCore
import SwiftUI

/// Presented only after an explicit Sign In or Continue in Browser action.
@MainActor
struct AccountSignInView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let profile: AccountProfile
    private let original: AccountProfile?
    let onVerified: (AccountProfile) -> Void
    let onClose: () -> Void

    @State private var signInTask: Task<Void, Never>?
    @State private var step: OAuthLoginStep?
    @State private var errorMessage: String?
    @State private var copiedCode = false
    @State private var browserFailed = false

    init(
        engine: UsageMonitorEngine,
        profile: AccountProfile,
        onVerified: @escaping (AccountProfile) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.engine = engine
        self.profile = profile
        self.original = engine.profiles.first { $0.id == profile.id }
        self.onVerified = onVerified
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Image(systemName: profile.provider.symbolName)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(ProviderTheme.accentColor(for: profile.provider))
                    .accessibilityHidden(true)

                Text(engine.settings.privateDashboard ? profile.provider.displayName : profile.label)
                    .font(.title2.weight(.semibold))
                    .lineLimit(2)

                if let errorMessage {
                    Label("Couldn’t connect", systemImage: "exclamationmark.triangle")
                        .font(.headline)
                    Text(errorMessage)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("No account changes were saved.")
                        .font(.callout)
                } else {
                    progress
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(22)
            .multilineTextAlignment(.center)
            Divider()
            HStack {
                if errorMessage == nil {
                    ProgressView().controlSize(.small)
                    Text(status).foregroundStyle(.secondary)
                }
                Spacer()
                Button(errorMessage == nil ? "Cancel" : "Close") {
                    cancel()
                    onClose()
                }
                .keyboardShortcut(.cancelAction)
                if errorMessage != nil, profile.provider != .antigravity, profile.provider != .claude {
                    Button("Try Again", action: start)
                        .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(width: 450, height: 338)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            if signInTask == nil && errorMessage == nil { start() }
        }
        .background(AccountWindowCloseObserver(action: cancel))
        .onDisappear(perform: cancel)
    }

    private var status: String {
        switch step {
        case .openingBrowser, .waitingForDeviceApproval: return "Waiting for approval…"
        case .exchangingToken: return "Completing sign-in…"
        case .verifyingAccount: return "Checking usage…"
        case nil: return "Starting sign-in…"
        }
    }

    @ViewBuilder
    private var progress: some View {
        switch step {
        case .openingBrowser(let url):
            Text("Approve access to \(profile.provider.displayName) in your default browser. This window will close once we’ve verified your account.")
                .fixedSize(horizontal: false, vertical: true)
            openButton(url)
        case .waitingForDeviceApproval(let code, let verificationURL, let openURL):
            Text("Confirm this code at \(verificationURL.host ?? profile.provider.displayName).")
            HStack(spacing: 12) {
                Text(code)
                    .font(.title2.monospaced().weight(.semibold))
                    .textSelection(.enabled)
                Button(copiedCode ? "Copied" : "Copy Code") {
                    let clipboard = NSPasteboard.general
                    clipboard.clearContents()
                    copiedCode = clipboard.setString(code, forType: .string)
                }
            }
            openButton(openURL)
        case .verifyingAccount:
            Text("ShadowTracker is checking your usage before saving this connection in Keychain.")
        case .exchangingToken:
            Text("Waiting for \(profile.provider.displayName) to finish signing you in.")
        case nil:
            Text("Preparing to open your default browser.")
        }
    }

    @ViewBuilder
    private func openButton(_ url: URL) -> some View {
        if browserFailed {
            Text("Couldn’t open the browser. Check your default browser and try again.")
                .font(.callout)
        }
        Button(browserFailed ? "Open Browser" : "Reopen Browser") { open(url) }
    }

    private func open(_ url: URL) {
        guard url.scheme?.lowercased() == "https", url.host != nil, url.user == nil, url.password == nil else {
            cancel()
            errorMessage = "The provider didn’t return a valid sign-in link."
            return
        }
        browserFailed = !NSWorkspace.shared.open(url)
    }

    private func start() {
        guard profile.provider != .claude else {
            errorMessage = "Use Edit Account to set up the local Claude Code status line."
            return
        }
        guard profile.provider != .antigravity else {
            errorMessage = "Use Edit Account to choose your local Antigravity account or Cockpit file."
            return
        }
        guard !engine.isDemoMode else {
            errorMessage = "Exit the preview to connect an account."
            return
        }
        cancel()
        errorMessage = nil
        copiedCode = false
        browserFailed = false
        step = nil
        signInTask = Task {
            do {
                let payload = try await OAuthManager.signIn(provider: profile.provider) { update in
                    await MainActor.run {
                        guard !Task.isCancelled else { return }
                        step = update
                        switch update {
                        case .openingBrowser(let url), .waitingForDeviceApproval(_, _, let url):
                            open(url)
                        case .exchangingToken, .verifyingAccount:
                            break
                        }
                    }
                }
                try Task.checkCancellation()
                step = .verifyingAccount
                let saved = try await AccountConnection(engine: engine).save(
                    profile, replacing: original,
                    credential: .webSession(id: profile.id, provider: profile.provider, payload: payload)
                )
                onVerified(saved)
            } catch {
                guard !Task.isCancelled else { return }
                step = nil
                errorMessage = failureDescription(error)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }

    private func failureDescription(_ error: Error) -> String {
        // The OAuth error may include a service response. Keep it out of the interface.
        if let failure = error as? AccountConnection.Failure { return failure.localizedDescription }
        if let oauth = error as? OAuthFlowError {
            switch oauth {
            case .expired: return "The sign-in link expired. Try again to open a new one."
            case .denied, .cancelled: return "Approval was declined. Try again when you’re ready."
            case .requestFailed: return oauth.localizedDescription
            default: break
            }
        }
        if let callback = error as? LoopbackCallbackServer.CallbackError {
            switch callback {
            case .timedOut: return "The browser didn’t respond in time. Try again to open a new link."
            case .authorizationDenied: return "Approval was declined. Try again when you’re ready."
            case .bindFailed: return "Couldn’t start the local sign-in callback. Try again or use a local account."
            default: break
            }
        }
        if error is URLError { return "Check your internet connection and try again." }
        return "Sign-in didn’t finish. Try again or connect a local account instead."
    }

    private func cancel() {
        signInTask?.cancel()
        signInTask = nil
    }
}
