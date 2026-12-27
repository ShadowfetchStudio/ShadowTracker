import Foundation

/// Scans the local macOS workstation for existing AI accounts across all 5 supported providers,
/// including multiple sibling profiles (e.g., `~/.codex`, `~/.codex-work`, `~/.codex-personal`)
/// and multi-account credential files (e.g., `~/.antigravity_cockpit/credentials.json`).
public enum AccountDiscovery {
    public static func discoverLocalAccounts() -> [AccountProfile] {
        (try? scan()) ?? []
    }

    /// A directory-only scan never falls through to the signed-in user's Keychain or CLI.
    public static func discoverLocalAccounts(homeDirectory: String) -> [AccountProfile] {
        (try? scan(homeDirectory: homeDirectory, includeSystemSources: false)) ?? []
    }

    public static func scan() throws -> [AccountProfile] {
        try scan(homeDirectory: NSHomeDirectory(), includeSystemSources: true)
    }

    static func scan(homeDirectory: String, includeSystemSources: Bool) throws -> [AccountProfile] {
        var found: [AccountProfile] = []
        let fm = FileManager.default

        let entries = try fm.contentsOfDirectory(
            at: URL(fileURLWithPath: homeDirectory), includingPropertiesForKeys: nil
        )

        // 1. Codex: ~/.codex and any ~/.codex-* / ~/.codex_* directories containing auth.json
        let codexDirs = matchingDotDirectories(in: entries, prefix: ".codex", requiredFile: "auth.json", fm: fm)
        for dir in codexDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".codex")
            let label = suffix.isEmpty ? "Codex · Default" : "Codex · \(suffix)"
            let authSource: AuthSource = dir.lastPathComponent == ".codex" && includeSystemSources ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .codex,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }

        // 2. Claude: ~/.claude and sibling profiles with an exported, credential-free status line
        let claudeDirs = matchingDotDirectories(in: entries, prefix: ".claude", requiredFile: ClaudeProbe.usageFileName, fm: fm)
        for dir in claudeDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".claude")
            let label = suffix.isEmpty ? "Claude · Default" : "Claude · \(suffix)"
            let authSource: AuthSource = dir.lastPathComponent == ".claude" && includeSystemSources ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .claude,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }
        // 3. Antigravity: multi-account ~/.antigravity_cockpit/credentials.json + macOS Keychain
        let cockpitPath = "\(homeDirectory)/.antigravity_cockpit/credentials.json"
        let agyAccounts = discoverAntigravityAccounts(atPath: cockpitPath)
        for accountKey in agyAccounts {
            found.append(AccountProfile(
                provider: .antigravity,
                label: "Antigravity · \(shortDisplayIdentifier(accountKey))",
                accountIdentifier: accountKey,
                authSource: .multiAccountFile(path: cockpitPath, accountKey: accountKey),
                sortOrder: found.count
            ))
        }
        if includeSystemSources, agyAccounts.isEmpty, KeychainHelper.containsSecret(service: "gemini", account: "antigravity") {
            found.append(AccountProfile(
                provider: .antigravity,
                label: "Antigravity · CLI",
                authSource: .keychain(service: "gemini", account: "antigravity"),
                sortOrder: found.count
            ))
        }

        // 4. Grok: ~/.grok and sibling ~/.grok-* directories containing auth.json
        let grokDirs = matchingDotDirectories(in: entries, prefix: ".grok", requiredFile: "auth.json", fm: fm)
        for dir in grokDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".grok")
            let label = suffix.isEmpty ? "Grok · Default" : "Grok · \(suffix)"
            let authSource: AuthSource = dir.lastPathComponent == ".grok" && includeSystemSources ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .grok,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }

        // 5. Muse: CLI binary + sibling ~/.muse-* profiles
        let museDirs = matchingDotDirectories(in: entries, prefix: ".muse", requiredFile: nil, fm: fm)
        if !museDirs.isEmpty {
            for dir in museDirs {
                let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".muse")
                let label = suffix.isEmpty ? "Muse · Default" : "Muse · \(suffix)"
                let authSource: AuthSource = dir.lastPathComponent == ".muse" && includeSystemSources ? .autoDetect : .customDirectory(path: dir.path)
                found.append(AccountProfile(
                    provider: .muse,
                    label: label,
                    authSource: authSource,
                    sortOrder: found.count
                ))
            }
        } else if includeSystemSources, ProbeUtilities.findExecutable(named: "muse") != nil {
            found.append(AccountProfile(
                provider: .muse,
                label: "Muse · Default",
                authSource: .autoDetect,
                sortOrder: found.count
            ))
        }

        return merge(discovered: found, into: [])
    }

    /// Merge newly discovered accounts into existing profiles without creating duplicates.
    public static func merge(discovered: [AccountProfile], into existing: [AccountProfile]) -> [AccountProfile] {
        var result = existing
        for candidate in discovered {
            let alreadyExists = result.contains { current in
                current.id == candidate.id || (current.provider == candidate.provider &&
                    sourceIdentity(current) == sourceIdentity(candidate))
            }
            if !alreadyExists {
                var copy = candidate
                copy.sortOrder = result.count
                result.append(copy)
            }
        }
        return result
    }

    // A display email can be shared by two organizations. Identify the actual source.
    static func sourceIdentity(_ profile: AccountProfile) -> AuthSource {
        func normalized(_ path: String) -> String {
            URL(fileURLWithPath: ProbeUtilities.expandPath(path)).standardizedFileURL.path
        }
        switch profile.authSource {
        case .customDirectory(let path):
            let resolved = normalized(path)
            if resolved == profile.provider.defaultConfigDirectory, profile.provider != .antigravity {
                return .autoDetect
            }
            return .customDirectory(path: resolved)
        case .cliProfile(let executable, let environment) where profile.provider == .muse:
            let home = normalized(environment["MUSE_HOME"] ?? profile.provider.defaultConfigDirectory)
            if let executable, !executable.isEmpty {
                return .cliProfile(executablePath: normalized(executable), environment: ["MUSE_HOME": home])
            }
            return home == profile.provider.defaultConfigDirectory ? .autoDetect : .customDirectory(path: home)
        case .multiAccountFile(let path, let key):
            return .multiAccountFile(path: normalized(path), accountKey: key)
        default: return profile.authSource
        }
    }

    private static func matchingDotDirectories(
        in entries: [URL],
        prefix: String,
        requiredFile: String?,
        fm: FileManager
    ) -> [URL] {
        return entries.filter { url in
            let name = url.lastPathComponent
            guard name == prefix || name.hasPrefix("\(prefix)-") || name.hasPrefix("\(prefix)_") else {
                return false
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else {
                return false
            }
            if let requiredFile {
                return fm.fileExists(atPath: url.appendingPathComponent(requiredFile).path, isDirectory: &isDir) && !isDir.boolValue
            }
            return true
        }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func profileSuffix(fromDirName name: String, base: String) -> String {
        guard name != base else { return "" }
        let stripped = name.dropFirst(base.count).trimmingCharacters(in: CharacterSet(charactersIn: "-_"))
        if stripped.isEmpty { return String(name.dropFirst(base.count)) }
        return stripped.replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    private static func discoverAntigravityAccounts(atPath path: String) -> [String] {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }
        func hasToken(_ entry: [String: Any]) -> Bool {
            let nested = entry["token"] as? [String: Any]
            return [entry["access_token"], entry["accessToken"], nested?["access_token"], nested?["accessToken"]]
                .contains { ($0 as? String)?.isEmpty == false }
        }
        func identifier(_ entry: [String: Any]) -> String? {
            [entry["email"], entry["id"]].compactMap { $0 as? String }.first { !$0.isEmpty }
        }
        if let accounts = root["accounts"] as? [[String: Any]] {
            return accounts.filter(hasToken).compactMap(identifier)
        }
        if hasToken(root) { return [identifier(root) ?? "Default"] }
        return root.compactMap { key, value in
            guard let entry = value as? [String: Any], hasToken(entry), !key.isEmpty else { return nil }
            return key
        }.sorted()
    }

    private static func shortDisplayIdentifier(_ identifier: String) -> String {
        if let atIndex = identifier.firstIndex(of: "@") {
            return String(identifier[..<atIndex])
        }
        return identifier
    }
}
