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
        case .antigravity: return "atom"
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
        case .claude: return "Folder containing shadowtracker-usage.json from the Claude Code status line"
        case .antigravity: return "Choose a folder containing credentials.json for one account. For multiple accounts, choose Antigravity Cockpit."
        case .grok: return "Directory containing auth.json (e.g. ~/.grok or ~/.grok-work)"
        case .muse: return "CLI profile home directory for `muse usage --json`"
        }
    }

    public var signInURL: URL {
        switch self {
        case .codex: return URL(string: "https://chatgpt.com")!
        case .claude: return URL(string: "https://claude.ai")!
        case .antigravity: return URL(string: "https://accounts.google.com")!
        case .grok: return URL(string: "https://grok.com")!
        case .muse: return URL(string: "https://dev.meta.ai")!
        }
    }

    public var cliBinaryName: String {
        switch self {
        case .codex: return "codex"
        case .claude: return "claude"
        case .antigravity: return "agy"
        case .grok: return "grok"
        case .muse: return "muse"
        }
    }

    public var cliHomeEnvVar: String {
        switch self {
        case .codex: return "CODEX_HOME"
        case .claude: return "CLAUDE_CONFIG_DIR"
        case .antigravity: return "ANTIGRAVITY_HOME"
        case .grok: return "GROK_HOME"
        case .muse: return "MUSE_HOME"
        }
    }

    public var cliLoginCommand: String {
        switch self {
        case .codex: return "codex login"
        case .claude: return "claude login"
        case .antigravity: return "agy login"
        case .grok: return "grok login"
        case .muse: return "muse login"
        }
    }
}

public extension ProviderKind {
    var usesLocalUsage: Bool { self == .antigravity || self == .claude }
}
