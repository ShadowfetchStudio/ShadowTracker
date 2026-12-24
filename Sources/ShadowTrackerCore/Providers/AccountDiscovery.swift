import Foundation

/// Scans the local macOS workstation for existing AI accounts across all 5 supported providers,
/// including multiple sibling profiles (e.g., `~/.codex`, `~/.codex-work`, `~/.codex-personal`)
/// and multi-account credential files (e.g., `~/.antigravity_cockpit/credentials.json`).
public enum AccountDiscovery {
    public static func discoverLocalAccounts(homeDirectory: String = NSHomeDirectory()) -> [AccountProfile] {
        var found: [AccountProfile] = []
        let fm = FileManager.default

        // 1. Codex: ~/.codex and any ~/.codex-* / ~/.codex_* directories containing auth.json
        let codexDirs = matchingDotDirectories(in: homeDirectory, prefix: ".codex", requiredFile: "auth.json", fm: fm)
        for dir in codexDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".codex")
            let label = suffix.isEmpty ? "Codex · Default" : "Codex · \(suffix)"
            let authSource: AuthSource = suffix.isEmpty ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .codex,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }

        // 2. Claude: ~/.claude and sibling ~/.claude-* directories, plus macOS Keychain
        let claudeDirs = matchingDotDirectories(in: homeDirectory, prefix: ".claude", requiredFile: ".credentials.json", fm: fm)
        for dir in claudeDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".claude")
            let label = suffix.isEmpty ? "Claude · Default" : "Claude · \(suffix)"
            let authSource: AuthSource = suffix.isEmpty ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .claude,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }
        if claudeDirs.isEmpty, KeychainHelper.readSecret(service: "Claude Code-credentials") != nil {
            found.append(AccountProfile(
                provider: .claude,
                label: "Claude · Keychain",
                authSource: .keychain(service: "Claude Code-credentials", account: nil),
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
        if agyAccounts.isEmpty, KeychainHelper.readSecret(service: "gemini", account: "antigravity") != nil {
            found.append(AccountProfile(
                provider: .antigravity,
                label: "Antigravity · CLI",
                authSource: .keychain(service: "gemini", account: "antigravity"),
                sortOrder: found.count
            ))
        }

        // 4. Grok: ~/.grok and sibling ~/.grok-* directories containing auth.json
        let grokDirs = matchingDotDirectories(in: homeDirectory, prefix: ".grok", requiredFile: "auth.json", fm: fm)
        for dir in grokDirs {
            let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".grok")
            let label = suffix.isEmpty ? "Grok · Default" : "Grok · \(suffix)"
            let authSource: AuthSource = suffix.isEmpty ? .autoDetect : .customDirectory(path: dir.path)
            found.append(AccountProfile(
                provider: .grok,
                label: label,
                authSource: authSource,
                sortOrder: found.count
            ))
        }

        // 5. Muse: CLI binary + sibling ~/.muse-* profiles
        let museDirs = matchingDotDirectories(in: homeDirectory, prefix: ".muse", requiredFile: nil, fm: fm)
        if !museDirs.isEmpty {
            for dir in museDirs {
                let suffix = profileSuffix(fromDirName: dir.lastPathComponent, base: ".muse")
                let label = suffix.isEmpty ? "Muse · Default" : "Muse · \(suffix)"
                let authSource: AuthSource = suffix.isEmpty ? .autoDetect : .customDirectory(path: dir.path)
                found.append(AccountProfile(
                    provider: .muse,
                    label: label,
                    authSource: authSource,
                    sortOrder: found.count
                ))
            }
        } else if ProbeUtilities.findExecutable(named: "muse") != nil {
            found.append(AccountProfile(
                provider: .muse,
                label: "Muse · Default",
                authSource: .autoDetect,
                sortOrder: found.count
            ))
        }

        return found
    }

    /// Merge newly discovered accounts into existing profiles without creating duplicates.
    public static func merge(discovered: [AccountProfile], into existing: [AccountProfile]) -> [AccountProfile] {
        var result = existing
        for candidate in discovered {
            let alreadyExists = result.contains { current in
                current.provider == candidate.provider &&
                (current.authSource == candidate.authSource ||
                 (current.accountIdentifier != nil && current.accountIdentifier == candidate.accountIdentifier))
            }
            if !alreadyExists {
                var copy = candidate
                copy.sortOrder = result.count
                result.append(copy)
            }
        }
        return result
    }

    private static func matchingDotDirectories(
        in homeDirectory: String,
        prefix: String,
        requiredFile: String?,
        fm: FileManager
    ) -> [URL] {
        let homeURL = URL(fileURLWithPath: homeDirectory)
        guard let entries = try? fm.contentsOfDirectory(
            at: homeURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: []
        ) else {
            return []
        }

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
                return fm.fileExists(atPath: url.appendingPathComponent(requiredFile).path)
            }
            return true
        }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func profileSuffix(fromDirName name: String, base: String) -> String {
        guard name != base else { return "" }
        let stripped = name.dropFirst(base.count).trimmingCharacters(in: CharacterSet(charactersIn: "-_"))
        return stripped.replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    private static func discoverAntigravityAccounts(atPath path: String) -> [String] {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }
        if let accounts = root["accounts"] as? [[String: Any]] {
            return accounts.compactMap { ($0["email"] as? String) ?? ($0["id"] as? String) }
        }
        if root["access_token"] != nil || root["accessToken"] != nil {
            return [(root["email"] as? String) ?? "Default"]
        }
        return root.keys.sorted()
    }

    private static func shortDisplayIdentifier(_ identifier: String) -> String {
        if let atIndex = identifier.firstIndex(of: "@") {
            return String(identifier[..<atIndex])
        }
        return identifier
    }
}
