import AppKit
import ShadowTrackerCore
import SwiftUI

/// Native macOS sheet to add or edit an individual AI account profile,
/// with built-in Sign In & live Account Verification.
struct AddEditAccountSheet: View {
    @ObservedObject var engine: UsageMonitorEngine
    let existingProfile: AccountProfile?
    let onSave: (AccountProfile) -> Void
    let onSignIn: (AccountProfile) -> Void
    let onCancel: () -> Void

    private enum SourceChoice: String, CaseIterable, Identifiable {
        case webSignIn = "In-App Sign In (Recommended)"
        case autoDetect = "Auto-Detect Default"
        case customDirectory = "Custom Folder (Multi-Account)"
        case multiAccountFile = "Multi-Account File Entry"
        case manualToken = "Manual Token (Keychain)"
        case cliProfile = "CLI Profile"
        var id: String { rawValue }
    }

    @State private var draftID: UUID
    @State private var provider: ProviderKind
    @State private var label: String
    @State private var accountIdentifier: String
    @State private var sourceChoice: SourceChoice
    @State private var customPath: String
    @State private var multiAccountKey: String
    @State private var manualTokenInput: String = ""
    @State private var cliExecutablePath: String
    @State private var isPinned: Bool
    @State private var isEnabled: Bool
    @State private var isVerifying: Bool = false
    @State private var verificationResult: AccountVerificationResult? = nil

    init(
        engine: UsageMonitorEngine,
        existingProfile: AccountProfile? = nil,
        onSave: @escaping (AccountProfile) -> Void,
        onSignIn: @escaping (AccountProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.engine = engine
        self.existingProfile = existingProfile
        self.onSave = onSave
        self.onSignIn = onSignIn
        self.onCancel = onCancel

        let initialProvider = existingProfile?.provider ?? .codex
        _draftID = State(initialValue: existingProfile?.id ?? UUID())
        _provider = State(initialValue: initialProvider)
        _label = State(initialValue: existingProfile?.label ?? "\(initialProvider.displayName) · Account")
        _accountIdentifier = State(initialValue: existingProfile?.accountIdentifier ?? "")
        _isPinned = State(initialValue: existingProfile?.isPinnedToMenuBar ?? false)
        _isEnabled = State(initialValue: existingProfile?.isEnabled ?? true)

        switch existingProfile?.authSource ?? .webSession(keychainAccount: "") {
        case .webSession:
            _sourceChoice = State(initialValue: .webSignIn)
            _customPath = State(initialValue: initialProvider.defaultConfigDirectory)
            _multiAccountKey = State(initialValue: "")
            _cliExecutablePath = State(initialValue: "")
        case .autoDetect, .keychain:
            _sourceChoice = State(initialValue: .autoDetect)
            _customPath = State(initialValue: initialProvider.defaultConfigDirectory)
            _multiAccountKey = State(initialValue: "")
            _cliExecutablePath = State(initialValue: "")
        case .customDirectory(let path):
            _sourceChoice = State(initialValue: .customDirectory)
            _customPath = State(initialValue: path)
            _multiAccountKey = State(initialValue: "")
            _cliExecutablePath = State(initialValue: "")
        case .multiAccountFile(let path, let key):
            _sourceChoice = State(initialValue: .multiAccountFile)
            _customPath = State(initialValue: path)
            _multiAccountKey = State(initialValue: key)
            _cliExecutablePath = State(initialValue: "")
        case .manualToken:
            _sourceChoice = State(initialValue: .manualToken)
            _customPath = State(initialValue: "")
            _multiAccountKey = State(initialValue: "")
            _cliExecutablePath = State(initialValue: "")
        case .cliProfile(let executable, let env):
            _sourceChoice = State(initialValue: .cliProfile)
            _customPath = State(initialValue: env["MUSE_HOME"] ?? env["CODEX_HOME"] ?? env["CLAUDE_CONFIG_DIR"] ?? env["GROK_HOME"] ?? "")
            _multiAccountKey = State(initialValue: "")
            _cliExecutablePath = State(initialValue: executable ?? "")
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(existingProfile == nil ? "Add AI Account" : "Edit Account")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 10)

            Form {
                Section("Account") {
                    Picker("Provider", selection: $provider) {
                        ForEach(ProviderKind.allCases) { kind in
                            Label(kind.displayName, systemImage: kind.symbolName).tag(kind)
                        }
                    }
                    .onChange(of: provider) { _, newKind in
                        if existingProfile == nil {
                            label = "\(newKind.displayName) · Account"
                            customPath = newKind.defaultConfigDirectory
                        }
                    }

                    TextField("Display Label", text: $label, prompt: Text("e.g. Codex · Work or Codex · Personal"))
                    TextField("Email / Account ID (Optional)", text: $accountIdentifier, prompt: Text("alex@studio.dev"))
                    Toggle("Enabled", isOn: $isEnabled)
                    Toggle("Pin to Menu Bar", isOn: $isPinned)
                }

                Section {
                    Picker("Credential Source", selection: $sourceChoice) {
                        ForEach(SourceChoice.allCases) { choice in
                            Text(choice.rawValue).tag(choice)
                        }
                    }

                    switch sourceChoice {
                    case .webSignIn:
                        HStack {
                            Text("Sign in inside an isolated ShadowTracker session just for this account.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                let draft = buildDraftProfile()
                                onSignIn(draft)
                            } label: {
                                Label("Sign In…", systemImage: "person.badge.key.fill")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }

                    case .autoDetect:
                        Text(provider.authSourceHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                    case .customDirectory:
                        HStack {
                            TextField("Profile Folder", text: $customPath, prompt: Text("~/.codex-work"))
                            Button("Browse…") { pickFolder(allowFiles: false) }
                        }
                        Text("Ideal for multiple accounts (e.g., ~/.codex-work, ~/.codex-personal, ~/.claude-2).")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                    case .multiAccountFile:
                        HStack {
                            TextField("Credentials File", text: $customPath, prompt: Text("~/.antigravity_cockpit/credentials.json"))
                            Button("Browse…") { pickFolder(allowFiles: true) }
                        }
                        TextField("Account Key / Email", text: $multiAccountKey, prompt: Text("you@gmail.com"))

                    case .manualToken:
                        SecureField("OAuth / Bearer Token", text: $manualTokenInput, prompt: Text("Stored securely in macOS Keychain"))
                        Text("Tokens are stored only in your local macOS Keychain, never in plain text.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                    case .cliProfile:
                        TextField("CLI Binary (Optional)", text: $cliExecutablePath, prompt: Text("/opt/homebrew/bin/muse"))
                        HStack {
                            TextField("Profile Home Folder", text: $customPath, prompt: Text("~/.muse-work"))
                            Button("Browse…") { pickFolder(allowFiles: false) }
                        }
                    }
                } header: {
                    Text("Credentials")
                }
            }
            .formStyle(.grouped)

            Divider()

            if let verificationResult {
                HStack(spacing: 6) {
                    Image(systemName: verificationResult.isVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(verificationResult.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                    Text(verificationResult.summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(
                    (verificationResult.isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                        .opacity(0.1)
                )
                Divider()
            }

            HStack {
                Button {
                    let draft = buildDraftProfile()
                    onSignIn(draft)
                } label: {
                    Label("Sign In…", systemImage: "person.badge.key")
                }

                Button {
                    Task { await verifyCurrentDraft() }
                } label: {
                    if isVerifying {
                        HStack(spacing: 4) {
                            ProgressView().controlSize(.mini)
                            Text("Verifying…")
                        }
                    } else {
                        Label("Verify", systemImage: "checkmark.shield")
                    }
                }
                .disabled(isVerifying)

                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button(existingProfile == nil ? "Add Account" : "Save Changes") {
                    onSave(buildDraftProfile())
                }
                .buttonStyle(.borderedProminent)
                .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 500, height: 520)
    }

    private func pickFolder(allowFiles: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = !allowFiles
        panel.canChooseFiles = allowFiles
        panel.showsHiddenFiles = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            customPath = url.path
        }
    }

    private func verifyCurrentDraft() async {
        isVerifying = true
        defer { isVerifying = false }
        let draft = buildDraftProfile()
        let result = await engine.verifyAccount(draft)
        verificationResult = result
        if let email = result.email, !email.isEmpty, accountIdentifier.isEmpty {
            accountIdentifier = email
        }
    }

    private func buildDraftProfile() -> AccountProfile {
        let id = draftID
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedIdentifier = accountIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)

        let authSource: AuthSource
        switch sourceChoice {
        case .webSignIn:
            authSource = .webSession(keychainAccount: WebSessionPayload.keychainAccount(for: id))
        case .autoDetect:
            authSource = .autoDetect
        case .customDirectory:
            authSource = .customDirectory(path: customPath.trimmingCharacters(in: .whitespacesAndNewlines))
        case .multiAccountFile:
            let key = multiAccountKey.trimmingCharacters(in: .whitespacesAndNewlines)
            authSource = .multiAccountFile(
                path: customPath.trimmingCharacters(in: .whitespacesAndNewlines),
                accountKey: key.isEmpty ? trimmedIdentifier : key
            )
        case .manualToken:
            let keychainKey = "account-\(id.uuidString)"
            let trimmedToken = manualTokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedToken.isEmpty {
                KeychainHelper.saveToken(trimmedToken, forAccountKey: keychainKey)
            }
            authSource = .manualToken(keychainAccount: keychainKey)
        case .cliProfile:
            let envKey = provider.cliHomeEnvVar
            let dir = customPath.trimmingCharacters(in: .whitespacesAndNewlines)
            let exec = cliExecutablePath.trimmingCharacters(in: .whitespacesAndNewlines)
            authSource = .cliProfile(
                executablePath: exec.isEmpty ? nil : exec,
                environment: dir.isEmpty ? [:] : [envKey: dir]
            )
        }

        return AccountProfile(
            id: id,
            provider: provider,
            label: trimmedLabel,
            accountIdentifier: trimmedIdentifier.isEmpty ? nil : trimmedIdentifier,
            authSource: authSource,
            isEnabled: isEnabled,
            isPinnedToMenuBar: isPinned,
            sortOrder: existingProfile?.sortOrder ?? 0
        )
    }
}
