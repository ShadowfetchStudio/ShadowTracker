import AppKit
import ShadowTrackerCore
import SwiftUI

/// Native macOS sheet to add or edit an individual AI account profile.
struct AddEditAccountSheet: View {
    let existingProfile: AccountProfile?
    let onSave: (AccountProfile) -> Void
    let onCancel: () -> Void

    private enum SourceChoice: String, CaseIterable, Identifiable {
        case autoDetect = "Auto-Detect Default"
        case customDirectory = "Custom Folder (Multi-Account)"
        case multiAccountFile = "Multi-Account File Entry"
        case manualToken = "Manual Token (Keychain)"
        case cliProfile = "CLI Profile"
        var id: String { rawValue }
    }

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

    init(
        existingProfile: AccountProfile? = nil,
        onSave: @escaping (AccountProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.existingProfile = existingProfile
        self.onSave = onSave
        self.onCancel = onCancel

        let initialProvider = existingProfile?.provider ?? .codex
        _provider = State(initialValue: initialProvider)
        _label = State(initialValue: existingProfile?.label ?? "\(initialProvider.displayName) · Account")
        _accountIdentifier = State(initialValue: existingProfile?.accountIdentifier ?? "")
        _isPinned = State(initialValue: existingProfile?.isPinnedToMenuBar ?? false)
        _isEnabled = State(initialValue: existingProfile?.isEnabled ?? true)

        switch existingProfile?.authSource ?? .autoDetect {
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
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button(existingProfile == nil ? "Add Account" : "Save Changes") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 460, height: 470)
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

    private func save() {
        let id = existingProfile?.id ?? UUID()
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedIdentifier = accountIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)

        let authSource: AuthSource
        switch sourceChoice {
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
            let envKey: String
            switch provider {
            case .muse: envKey = "MUSE_HOME"
            case .codex: envKey = "CODEX_HOME"
            case .claude: envKey = "CLAUDE_CONFIG_DIR"
            case .grok: envKey = "GROK_HOME"
            case .antigravity: envKey = "ANTIGRAVITY_HOME"
            }
            let dir = customPath.trimmingCharacters(in: .whitespacesAndNewlines)
            let exec = cliExecutablePath.trimmingCharacters(in: .whitespacesAndNewlines)
            authSource = .cliProfile(
                executablePath: exec.isEmpty ? nil : exec,
                environment: dir.isEmpty ? [:] : [envKey: dir]
            )
        }

        let profile = AccountProfile(
            id: id,
            provider: provider,
            label: trimmedLabel,
            accountIdentifier: trimmedIdentifier.isEmpty ? nil : trimmedIdentifier,
            authSource: authSource,
            isEnabled: isEnabled,
            isPinnedToMenuBar: isPinned,
            sortOrder: existingProfile?.sortOrder ?? 0
        )
        onSave(profile)
    }
}
