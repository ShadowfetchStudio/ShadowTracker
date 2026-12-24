import Foundation

/// Supported AI subscription & coding agent providers.
public enum ProviderKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case codex
    case claude
    case antigravity
    case grok
    case muse

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .codex: return "Codex"
        case .claude: return "Claude"
        case .antigravity: return "Antigravity"
        case .grok: return "Grok"
        case .muse: return "Muse"
        }
    }

    public var subtitle: String {
        switch self {
        case .codex: return "OpenAI ChatGPT & Codex CLI"
        case .claude: return "Anthropic Claude Code"
        case .antigravity: return "Google Antigravity (agy)"
        case .grok: return "xAI Grok & SuperGrok"
        case .muse: return "Meta Muse Code"
        }
    }

    public var symbolName: String {
        switch self {
        case .codex: return "chevron.left.forwardslash.chevron.right"
        case .claude: return "sparkles"
        case .antigravity: return "orbit"
        case .grok: return "bolt.fill"
        case .muse: return "wand.and.stars"
        }
    }

    public var defaultConfigDirectory: String {
        let home = NSHomeDirectory()
        switch self {
        case .codex: return "\(home)/.codex"
        case .claude: return "\(home)/.claude"
        case .antigravity: return "\(home)/.antigravity_cockpit"
        case .grok: return "\(home)/.grok"
        case .muse: return "\(home)/.muse"
        }
    }

    public var authSourceHint: String {
        switch self {
        case .codex: return "Directory containing auth.json (e.g. ~/.codex or ~/.codex-work)"
        case .claude: return "Directory containing .credentials.json (e.g. ~/.claude) or Keychain"
        case .antigravity: return "Path to credentials.json, account email, or macOS Keychain"
        case .grok: return "Directory containing auth.json (e.g. ~/.grok or ~/.grok-work)"
        case .muse: return "CLI profile home directory for `muse usage --json`"
        }
    }
}
