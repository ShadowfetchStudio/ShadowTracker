import AppKit
import ShadowTrackerCore
import SwiftUI

@MainActor
struct AddEditAccountSheet: View {
    @ObservedObject var engine: UsageMonitorEngine
    let onSave: (AccountProfile) -> Void
    let onSignIn: (AccountProfile) -> Void
    let onCancel: () -> Void

    @State private var draft: AccountSetupDraft
    @State private var token = ""
    @State private var errorMessage: String?
    @State private var saveTask: Task<Void, Never>?
    @State private var copiedCommand = false

    init(
        engine: UsageMonitorEngine,
        existingProfile: AccountProfile? = nil,
        onSave: @escaping (AccountProfile) -> Void,
        onSignIn: @escaping (AccountProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.engine = engine
        self.onSave = onSave
        self.onSignIn = onSignIn
        self.onCancel = onCancel
        _draft = State(initialValue: AccountSetupDraft(existing: existingProfile, profiles: engine.profiles))
    }

    private var validationError: String? {
        if engine.isDemoMode { return "Exit preview to finish editing this account." }
        let current = engine.profiles.first { $0.id == draft.id }
        guard current?.matchesEditor(draft.original) ?? (draft.original == nil) else {
            return "This account changed. Close this window and reopen the editor to review the latest settings."
        }
        return draft.validationError(among: engine.profiles, token: token)
    }

    private var subtitle: String {
        if let original = draft.original, original.provider == .claude {
            switch original.authSource {
            case .autoDetect, .customDirectory: break
            default: return "Choose a Claude Code status line folder to replace this sign-in."
            }
        }
        return draft.original?.accountIdentifier ?? "Give each account a name you’ll recognize in the menu bar."
    }

    private var primaryAction: String {
        if draft.provider == .claude {
            if draft.original == nil { return "Check File & Add" }
            return draft.original?.authSource == draft.profile().authSource ? "Save Changes" : "Check File & Save"
        }
        if draft.requiresBrowser { return "Continue in Browser" }
        if draft.original == nil { return "Verify & Add Account" }
        if draft.original?.authSource != draft.profile().authSource || !token.isEmpty {
            return "Verify & Save"
        }
        return "Save Changes"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: draft.provider.symbolName)
                    .font(.title2)
                    .foregroundStyle(ProviderTheme.accentColor(for: draft.provider))
                    .frame(width: 36, height: 36)
                    .background(ProviderTheme.accentColor(for: draft.provider).opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(draft.original == nil ? "Connect an account" : "Account details")
                        .font(.headline)
                    Text(subtitle)
                        .foregroundStyle(.primary.opacity(0.88))
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 6)

            Form {
                Section {
                    if draft.original == nil {
                        Picker("Provider", selection: Binding(
                            get: { draft.provider },
                            set: { provider in
                                token = ""
                                errorMessage = nil
                                draft.select(provider, profiles: engine.profiles)
                            }
                        )) {
                            ForEach(ProviderKind.allCases) { provider in
                                Text(provider.displayName).tag(provider)
                            }
                        }
                    } else {
                        LabeledContent("Provider", value: draft.provider.displayName)
                    }
                    TextField("Account name", text: $draft.label, prompt: Text("Work or Personal"))
                }

                Section {
                    Picker(draft.provider == .claude ? "Usage folder" : "Connect using", selection: $draft.source) {
                        ForEach(draft.sources) { source in
                            if draft.provider == .claude {
                                Text(source == .local ? "Default (~/.claude)" : "Custom folder").tag(source)
                            } else {
                                Text(source.rawValue).tag(source)
                            }
                        }
                    }
                    .onChange(of: draft.source) {
                        token = ""
                        errorMessage = nil
                    }
                    sourceOptions
                    if draft.provider == .claude { statusLineHelper }
                } footer: {
                    Text(sourceHelp)
                        .foregroundStyle(Color.primary.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Section {
                    if draft.original != nil {
                        Toggle("Track this account", isOn: $draft.isEnabled)
                    }
                    Toggle("Pin usage to the menu bar", isOn: $draft.isPinned)
                        .disabled(!draft.isEnabled)
                }
            }
            .formStyle(.grouped)
            .disabled(saveTask != nil)
            .onChange(of: draft.profile()) {
                errorMessage = nil
                copiedCommand = false
            }
            .onChange(of: token) { errorMessage = nil }

            if let message = validationError ?? errorMessage {
                Label(message, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
            }

            Divider()
            HStack {
                if saveTask != nil {
                    ProgressView().controlSize(.small)
                    Text("Checking account…").foregroundStyle(.primary.opacity(0.88))
                }
                Spacer()
                Button("Cancel") {
                    cancel()
                    onCancel()
                }
                .keyboardShortcut(.cancelAction)

                Button(primaryAction, action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(saveTask != nil || validationError != nil)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(width: 500, height: draft.original == nil ? 430 : (draft.provider == .claude ? 520 : 490))
        .background(Color(nsColor: .windowBackgroundColor))
        .background(AccountWindowCloseObserver(action: cancel))
        .onChange(of: engine.isDemoMode) {
            if engine.isDemoMode { cancel() }
        }
        .onDisappear(perform: cancel)
    }

    @ViewBuilder
    private var sourceOptions: some View {
        switch draft.source {
        case .browser:
            if !draft.requiresBrowser {
                Button("Sign In Again…") { onSignIn(draft.profile()) }
                    .disabled(validationError != nil)
            }
        case .folder:
            folderField
        case .cockpit:
            HStack {
                TextField("Credentials file", text: $draft.cockpitFile)
                Button("Choose…") { choose(.cockpit) }
                    .accessibilityLabel("Choose Cockpit credentials file")
            }
            TextField("Account key", text: $draft.accountKey, prompt: Text("Email or account ID"))
        case .token:
            SecureField("Access token", text: $token,
                        prompt: Text(draft.hasStoredToken && !draft.needsReconnection ? "Leave blank to keep the saved token" : "Paste token"))
        case .cli:
            HStack {
                LabeledContent("Muse executable", value: draft.executable.isEmpty ? "Find automatically" : draft.executable)
                    .lineLimit(1).truncationMode(.middle)
                if !draft.executable.isEmpty {
                    Button("Clear") { draft.executable = "" }
                        .accessibilityLabel("Find Muse automatically")
                }
                Button("Choose…") { choose(.cli) }
                    .accessibilityLabel("Choose Muse executable")
            }
            folderField
        case .existing:
            if let original = draft.original {
                Text(original.authSource.summary)
            }
        case .local: EmptyView()
        }
    }

    private var folderField: some View {
        HStack {
            TextField("Profile folder", text: $draft.folder,
                      prompt: Text(draft.source == .cli ? "Optional" : draft.provider.defaultConfigDirectory))
            Button("Choose…") { choose(.folder) }
                .accessibilityLabel("Choose profile folder")
        }
    }

    private static let statusLineURL = Bundle.main.url(forResource: "claude-statusline", withExtension: "py")

    @ViewBuilder
    private var statusLineHelper: some View {
        if let url = Self.statusLineURL {
            LabeledContent("Requires Python 3") {
                Button("Reveal in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                let command = draft.statusLineCommand(helper: url)
                Button(copiedCommand ? "Copied" : "Copy Command") {
                    guard let command else { return }
                    let clipboard = NSPasteboard.general
                    clipboard.clearContents()
                    copiedCommand = clipboard.setString(command, forType: .string)
                }
                .disabled(command == nil)
            }
        } else {
            Text("Open the bundled ShadowTracker app to use the Claude Code helper.")
                .font(.callout)
        }
    }

    private var sourceHelp: String {
        if draft.needsReconnection {
            if draft.requiresBrowser {
                return "Choose Continue in Browser to verify this connection."
            }
            return draft.source == .token
                ? "Enter a new token to resume tracking. This older connection can’t be matched to a provider."
                : "Choose Sign In Again to confirm which provider owns this older connection."
        }
        if draft.provider == .claude {
            guard Self.statusLineURL != nil else {
                return "Already exporting usage from Claude Code? Choose the folder containing \(ClaudeProbe.usageFileName). ShadowTracker reads only that file."
            }
            return "Save your previous Claude Code status line. Set statusLine.type to command and paste the copied command into statusLine.command. A response with usage limits creates shadowtracker-usage.json in this folder. ShadowTracker reads only that file."
        }
        switch draft.source {
        case .browser:
            return draft.requiresBrowser
                ? "Approve access in your default browser. ShadowTracker checks your usage before saving the session in Keychain."
                : "Sign in again if your browser session is missing or has expired."
        case .local:
            switch draft.provider {
            case .antigravity:
                return "Use your existing Antigravity sign-in on this Mac. For multiple accounts, choose Antigravity Cockpit and enter the account key."
            case .muse: return "Reads usage from the Muse CLI on this Mac. Sign in to Muse first."
            case .claude: return draft.provider.authSourceHint
            case .codex, .grok:
                return "Read auth.json from the default \(draft.provider.displayName) folder. Choose Profile folder for another account."
            }
        case .folder: return draft.provider.authSourceHint
        case .cockpit: return "Enter the exact account key from credentials.json to track only that account."
        case .token: return "The token goes to \(draft.provider.displayName) for verification. Only verified tokens are saved in Keychain."
        case .cli: return "Choose a trusted Muse executable. ShadowTracker runs it with usage --json to read this profile."
        case .existing: return "Your current connection will be kept when you save changes."
        }
    }

    private func choose(_ source: AccountSetupDraft.Source) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = source == .folder
        panel.canChooseFiles = source != .folder
        panel.showsHiddenFiles = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        switch source {
        case .folder: draft.folder = url.path
        case .cockpit: draft.cockpitFile = url.path
        case .cli:
            guard FileManager.default.isExecutableFile(atPath: url.path) else {
                errorMessage = "Choose an executable Muse command."
                return
            }
            draft.executable = url.path
        default: break
        }
    }

    private func submit() {
        guard validationError == nil, saveTask == nil else { return }
        let profile = draft.profile()
        if draft.requiresBrowser {
            onSignIn(profile)
            return
        }

        errorMessage = nil
        let credential: ProbeCredentials? = draft.source == .token && !token.isEmpty
            ? .manualToken(id: profile.id, provider: profile.provider, token: token)
            : nil
        saveTask = Task {
            defer { saveTask = nil }
            do {
                let saved = try await AccountConnection(engine: engine).save(
                    profile, replacing: draft.original, credential: credential
                )
                token = ""
                onSave(saved)
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
        }
    }

    private func cancel() {
        saveTask?.cancel()
        token = ""
    }
}

/// A retained hosting window can close without immediately removing its SwiftUI view.
struct AccountWindowCloseObserver: NSViewRepresentable {
    let action: () -> Void

    func makeNSView(context: Context) -> Anchor { Anchor() }

    func updateNSView(_ view: Anchor, context: Context) {
        view.action = action
    }

    final class Anchor: NSView {
        var action: (() -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let center = NotificationCenter.default
            center.removeObserver(self, name: NSWindow.willCloseNotification, object: nil)
            if let window {
                center.addObserver(self, selector: #selector(windowClosing), name: NSWindow.willCloseNotification, object: window)
            }
        }

        @objc private func windowClosing() { action?() }
    }
}
