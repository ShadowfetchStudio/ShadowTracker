import Foundation

/// Editable settings only. A draft never contains the user's secret or writes to disk.
public struct AccountSetupDraft {
    public enum Source: String, Identifiable {
        case browser = "Default browser"
        case local = "Default local account"
        case folder = "Profile folder"
        case cockpit = "Antigravity Cockpit"
        case token = "Access token"
        case cli = "Custom Muse CLI"
        case existing = "Current connection"

        public var id: Self { self }
    }

    public let original: AccountProfile?
    public let id: UUID
    public private(set) var provider: ProviderKind
    public var label: String
    public var isPinned: Bool
    public var isEnabled: Bool
    public var source: Source
    private let initialSource: Source
    public var folder = ""
    public var cockpitFile = "~/.antigravity_cockpit/credentials.json"
    public var accountKey = ""
    public var executable = ""

    public init(existing: AccountProfile? = nil, profiles: [AccountProfile]) {
        original = existing
        id = existing?.id ?? UUID()
        let kind = existing?.provider ?? .codex
        provider = kind
        label = existing?.label ?? Self.suggestedLabel(kind, profiles: profiles)
        isPinned = existing?.isPinnedToMenuBar ?? false
        isEnabled = existing?.isEnabled ?? true
        switch existing?.authSource {
        case nil: source = .browser
        case .autoDetect: source = .local
        case .customDirectory(let path):
            source = .folder
            folder = path
        case _ where kind == .claude:
            // Legacy credentials stay untouched until a status-line reading is verified.
            source = .local
        case .webSession where kind != .antigravity: source = .browser
        case .multiAccountFile(let path, let key) where kind == .antigravity:
            source = .cockpit
            cockpitFile = path
            accountKey = key
        case .manualToken: source = .token
        case .cliProfile(let path, let environment) where kind == .muse:
            source = .cli
            executable = path ?? ""
            folder = environment[kind.cliHomeEnvVar] ?? ""
        default: source = .existing
        }
        initialSource = source
    }

    public var sources: [Source] {
        if provider == .claude { return [.local, .folder] }
        var choices: [Source] = provider == .antigravity ? [.local, .cockpit] : [.browser, .local]
        choices.append(.folder)
        if provider == .muse { choices.append(.cli) }
        choices.append(.token)
        if initialSource == .existing {
            choices.append(.existing)
        }
        return choices
    }

    public mutating func select(_ kind: ProviderKind, profiles: [AccountProfile]) {
        // Changing the provider of a saved connection could send its secret to another service.
        guard original == nil, kind != provider else { return }
        if label == Self.suggestedLabel(provider, profiles: profiles) {
            label = Self.suggestedLabel(kind, profiles: profiles)
        }
        provider = kind
        source = kind == .antigravity || kind == .claude ? .local : .browser
        folder = ""
        accountKey = ""
        executable = ""
        cockpitFile = "~/.antigravity_cockpit/credentials.json"
    }

    public var needsReconnection: Bool {
        guard let original, !original.hasBoundCredential else { return false }
        return (source == .browser && original.authSource == profile().authSource) ||
            (source == .token && hasStoredToken)
    }

    public var hasStoredToken: Bool {
        guard provider != .claude else { return false }
        if case .manualToken(let key) = original?.authSource { return !key.isEmpty }
        return false
    }

    public var requiresBrowser: Bool {
        guard source == .browser, sources.contains(.browser) else { return false }
        if case .webSession(let key) = original?.authSource { return key.isEmpty }
        return true
    }

    private static func suggestedLabel(_ provider: ProviderKind, profiles: [AccountProfile]) -> String {
        let taken = Set(profiles.filter { $0.provider == provider }.map { $0.label.lowercased() })
        let name = provider.displayName
        var number = taken.count + 1
        var suggestion = number == 1 ? name : "\(name) \(number)"
        while taken.contains(suggestion.lowercased()) {
            number += 1
            suggestion = "\(name) \(number)"
        }
        return suggestion
    }

    public func validationError(among profiles: [AccountProfile], token: String) -> String? {
        let name = label.trimmed
        if name.isEmpty { return "Enter a name to recognize this account." }
        if !sources.contains(source) { return "Choose a connection for \(provider.displayName)." }
        if name != original?.label && profiles.contains(where: {
            $0.id != id && $0.provider == provider && $0.label.caseInsensitiveCompare(name) == .orderedSame
        }) { return "Choose a different name, such as Work or Personal." }

        switch source {
        case .token:
            if !hasStoredToken || !token.isEmpty {
                guard ProbeCredentials.bearer(token) != nil else {
                    return "Paste just the access token, without a prefix or a credential file."
                }
            }
        case .folder:
            if !folder.isAbsolute { return "Choose a profile folder for \(provider.displayName)." }
        case .cockpit:
            if !cockpitFile.isAbsolute { return "Choose your Cockpit credentials file." }
            if accountKey.trimmed.isEmpty { return "Enter the email or account ID shown in Cockpit." }
        case .cli:
            if !executable.isEmpty && !executable.isAbsolute { return "Choose the Muse executable." }
            if !folder.isEmpty && !folder.isAbsolute { return "Choose the Muse profile folder." }
            if executable.isEmpty && folder.isEmpty { return "Choose a Muse executable or profile folder." }
        default: break
        }

        let candidate = profile()
        if source != .browser && source != .token && candidate.authSource != original?.authSource,
           let other = profiles.first(where: {
               $0.provider == provider && $0.id != id &&
                   AccountDiscovery.sourceIdentity(candidate) == AccountDiscovery.sourceIdentity($0)
           }) {
            return "Already connected as \(other.label). Choose a different account."
        }
        return nil
    }

    /// This is shown to the user for their Claude Code configuration. The app never runs it.
    public func statusLineCommand(helper: URL) -> String? {
        guard provider == .claude, sources.contains(source), helper.isFileURL else { return nil }
        func quote(_ value: String) -> String {
            "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
        }
        var command = "python3 " + quote(helper.path)
        if source == .folder {
            guard folder.isAbsolute else { return nil }
            command += " --directory " + quote(ProbeUtilities.expandPath(folder.trimmed))
        }
        return command
    }

    public func profile() -> AccountProfile {
        let auth: AuthSource
        switch sources.contains(source) ? source : .local {
        case .browser:
            if case .webSession = original?.authSource, let original { auth = original.authSource }
            else { auth = .webSession(keychainAccount: WebSessionPayload.keychainAccount(for: id)) }
        case .local: auth = .autoDetect
        case .folder: auth = .customDirectory(path: folder.trimmed)
        case .cockpit: auth = .multiAccountFile(path: cockpitFile.trimmed, accountKey: accountKey.trimmed)
        case .token:
            if hasStoredToken, let original { auth = original.authSource }
            else { auth = .manualToken(keychainAccount: "account-\(id.uuidString)") }
        case .cli:
            var environment: [String: String] = [:]
            if case .cliProfile(_, let stored) = original?.authSource { environment = stored }
            environment[provider.cliHomeEnvVar] = folder.trimmed.isEmpty ? nil : folder.trimmed
            auth = .cliProfile(executablePath: executable.trimmed.isEmpty ? nil : executable.trimmed,
                               environment: environment)
        case .existing: auth = original?.authSource ?? .autoDetect
        }
        var result = original ?? AccountProfile(id: id, provider: provider, label: label.trimmed)
        result.label = label.trimmed
        result.isEnabled = isEnabled
        result.isPinnedToMenuBar = isEnabled && isPinned
        if result.authSource != auth {
            result.accountIdentifier = source == .cockpit ? accountKey.trimmed : nil
        }
        result.authSource = auth
        return result
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isAbsolute: Bool { trimmed.hasPrefix("/") || trimmed.hasPrefix("~/") }
}
