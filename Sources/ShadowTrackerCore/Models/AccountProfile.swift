import CryptoKit
import Foundation

/// How ShadowTracker locates credentials for a specific account profile.
public enum AuthSource: Codable, Hashable, Sendable {
    /// Automatically inspect default local credential locations for the provider.
    case autoDetect
    /// Read credentials from a specific directory (e.g., ~/.codex-work, ~/.claude-personal).
    case customDirectory(path: String)
    /// Read a specific account entry from a multi-account credentials file (e.g., Antigravity Cockpit).
    case multiAccountFile(path: String, accountKey: String)
    /// Read from macOS Keychain (service + optional account name).
    case keychain(service: String, account: String?)
    /// Use a manually stored bearer token kept securely in macOS Keychain under this reference key.
    case manualToken(keychainAccount: String)
    /// Browser authorization stored in the macOS Keychain.
    case webSession(keychainAccount: String)
    /// Invoke a provider CLI with optional custom environment variables (e.g. MUSE_HOME, CODEX_HOME).
    case cliProfile(executablePath: String?, environment: [String: String])

    // App-owned references rotate at reconnect. Their migration requires
    // matching provider and verified identity instead of a stable local path.
    var readingFingerprint: Data? {
        switch self {
        case .manualToken, .webSession: return nil
        default:
            let encoder = JSONEncoder()
            encoder.outputFormatting = .sortedKeys
            guard let bytes = try? encoder.encode(self) else { return nil }
            return Data(SHA256.hash(data: bytes))
        }
    }

    public var summary: String {
        switch self {
        case .autoDetect:
            return "Auto-detected"
        case .customDirectory(let path):
            return Self.abbreviateHome(path)
        case .multiAccountFile(let path, let key):
            return "\(key) (\(Self.abbreviateHome(path)))"
        case .keychain(let service, let account):
            if let account, !account.isEmpty {
                return "Keychain · \(service)/\(account)"
            }
            return "Keychain · \(service)"
        case .manualToken:
            return "Stored Token (Keychain)"
        case .webSession:
            return "Browser sign-in · Keychain"
        case .cliProfile(let executable, let env):
            if let home = env["MUSE_HOME"] ?? env["CODEX_HOME"] ?? env["CLAUDE_CONFIG_DIR"] ?? env["GROK_HOME"] {
                return "CLI · \(Self.abbreviateHome(home))"
            }
            return executable.map { "CLI · \($0)" } ?? "CLI Profile"
        }
    }

    private static func abbreviateHome(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}

/// A single tracked AI account. Users can maintain any number of separate accounts per provider
/// (e.g., "Codex · Work 1", "Codex · Work 2", "Codex · Personal").
public struct AccountProfile: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var provider: ProviderKind
    public var label: String
    public var accountIdentifier: String?
    public var authSource: AuthSource
    public var isEnabled: Bool
    public var isPinnedToMenuBar: Bool
    public var sortOrder: Int
    public var notes: String?

    public init(
        id: UUID = UUID(),
        provider: ProviderKind,
        label: String,
        accountIdentifier: String? = nil,
        authSource: AuthSource = .autoDetect,
        isEnabled: Bool = true,
        isPinnedToMenuBar: Bool = false,
        sortOrder: Int = 0,
        notes: String? = nil
    ) {
        self.id = id
        self.provider = provider
        self.label = label
        self.accountIdentifier = accountIdentifier
        self.authSource = authSource
        self.isEnabled = isEnabled
        self.isPinnedToMenuBar = isPinnedToMenuBar
        self.sortOrder = sortOrder
        self.notes = notes
    }
}

extension AccountProfile {
    /// The primary repair action should preserve the selected connection method.
    public var repairsInEditor: Bool {
        if provider.usesLocalUsage { return true }
        switch authSource {
        case .manualToken: return true
        case .webSession: return false
        default: return true
        }
    }

    // A provider or signed-in user may change without changing the folder.
    // Keep this separate from the path marker so a missing cache does not
    // make another user's trend look like a match.
    var readingIdentity: Data {
        let value = accountIdentifier ?? ""
        let canonical = value.contains("@") ? value.lowercased() : value
        return Data(SHA256.hash(data: Data((provider.rawValue + "\0" + canonical).utf8)))
    }

    /// Moving an account changes its row, never the fields an editor can save.
    public func matchesEditor(_ original: AccountProfile?) -> Bool {
        guard var original else { return false }
        original.sortOrder = sortOrder
        return original == self
    }

    // A legacy multi-account Muse file does not identify a CLI home.
    // Its historical readings must stay hidden just like an unbound token.
    var acceptsSavedReadings: Bool {
        if provider == .muse, case .multiAccountFile = authSource { return false }
        return hasBoundCredential
    }

    /// Old app-owned references did not record the selected provider. A user who
    /// changed services in the old editor must reconnect before any credential read.
    var hasBoundCredential: Bool {
        let prefix: String
        let key: String
        switch authSource {
        case .webSession(let value): prefix = "websession-"; key = value
        case .manualToken(let value): prefix = "account-"; key = value
        default: return true
        }
        let binding = prefix + provider.rawValue + "-"
        return key.hasPrefix(binding) && UUID(uuidString: String(key.dropFirst(binding.count))) != nil
    }
}
