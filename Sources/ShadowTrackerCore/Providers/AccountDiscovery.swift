import Darwin
import Foundation

/// Scans the local macOS workstation for existing AI accounts across all 5 supported providers,
/// including multiple sibling profiles (e.g., `~/.codex`, `~/.codex-work`, `~/.codex-personal`)
/// and multi-account credential files (e.g., `~/.antigravity_cockpit/credentials.json`).
public enum AccountDiscovery {
    public enum Issue: LocalizedError, Sendable, Equatable {
        case cockpitAccess
        case cockpitFormat
        case profileAccess(providers: Set<ProviderKind>, cockpitMalformed: Bool)

        public var errorDescription: String? {
            switch self {
            case .cockpitAccess:
                return "Scan incomplete. Check read access to Antigravity Cockpit’s credentials.json, then choose Scan Again."
            case .cockpitFormat:
                return "Scan incomplete. Some Antigravity accounts couldn’t be read. Update credentials.json in Cockpit, then choose Scan Again."
            case .profileAccess(let providers, let cockpitMalformed):
                let names = ListFormatter.localizedString(byJoining: providers.map(\.displayName).sorted())
                let repair = cockpitMalformed ? " Update credentials.json in Antigravity Cockpit." : ""
                return "Scan incomplete. Check read access to profile folders and files for \(names).\(repair) Then choose Scan Again."
            }
        }
    }

    public struct ScanReport: Sendable {
        public let profiles: [AccountProfile]
        public let issue: Issue?

        public func candidates(excluding existing: [AccountProfile]) -> [AccountProfile] {
            Array(AccountDiscovery.merge(discovered: profiles, into: existing).dropFirst(existing.count))
        }

        /// Every scan allocates new IDs. Carry consent only to matching sources still offered.
        public func selection(keeping previous: [AccountProfile], excluding existing: [AccountProfile]) -> Set<UUID> {
            Set(candidates(excluding: existing).filter { candidate in
                previous.contains {
                    $0.provider == candidate.provider && sourceIdentity($0) == sourceIdentity(candidate)
                }
            }.map(\.id))
        }
    }

    public static func discoverLocalAccounts() -> [AccountProfile] {
        (try? scanReport().profiles) ?? []
    }

    /// A directory-only scan never falls through to the signed-in user's Keychain or CLI.
    public static func discoverLocalAccounts(homeDirectory: String) -> [AccountProfile] {
        (try? scanReport(homeDirectory: homeDirectory, includeSystemSources: false).profiles) ?? []
    }

    public static func scan() throws -> [AccountProfile] {
        try scan(homeDirectory: NSHomeDirectory(), includeSystemSources: true)
    }

    static func scan(homeDirectory: String, includeSystemSources: Bool) throws -> [AccountProfile] {
        let report = try scanReport(homeDirectory: homeDirectory, includeSystemSources: includeSystemSources)
        if let issue = report.issue { throw issue }
        return report.profiles
    }

    /// Unlike the all-or-error scan, this keeps usable matches alongside recovery advice.
    public static func scanReport() throws -> ScanReport {
        try scanReport(homeDirectory: NSHomeDirectory(), includeSystemSources: true)
    }

    static func scanReport(
        homeDirectory: String, includeSystemSources: Bool,
        readCockpit: (URL) throws -> Data = { try Data(contentsOf: $0) }
    ) throws -> ScanReport {
        var found: [AccountProfile] = []
        var inaccessible = Set<ProviderKind>()
        let fm = FileManager.default

        let entries = try fm.contentsOfDirectory(
            at: URL(fileURLWithPath: homeDirectory), includingPropertiesForKeys: nil
        )

        // 1. Codex: ~/.codex and any ~/.codex-* / ~/.codex_* directories containing auth.json
        let codexDirs = matchingDotDirectories(in: entries, provider: .codex, requiredFile: "auth.json", inaccessible: &inaccessible)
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
        let claudeDirs = matchingDotDirectories(in: entries, provider: .claude, requiredFile: ClaudeProbe.usageFileName, inaccessible: &inaccessible)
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
        let (agyAccounts, cockpitIssue) = discoverAntigravityAccounts(atPath: cockpitPath, read: readCockpit)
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
        let grokDirs = matchingDotDirectories(in: entries, provider: .grok, requiredFile: "auth.json", inaccessible: &inaccessible)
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
        let museDirs = matchingDotDirectories(in: entries, provider: .muse, requiredFile: nil, inaccessible: &inaccessible)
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
        } else if includeSystemSources, !inaccessible.contains(.muse), defaultMuseExecutable() != nil {
            found.append(AccountProfile(
                provider: .muse,
                label: "Muse · Default",
                authSource: .autoDetect,
                sortOrder: found.count
            ))
        }

        var issue = cockpitIssue
        if !inaccessible.isEmpty {
            if cockpitIssue == .cockpitAccess { inaccessible.insert(.antigravity) }
            issue = .profileAccess(providers: inaccessible, cockpitMalformed: cockpitIssue == .cockpitFormat)
        }
        return ScanReport(profiles: merge(discovered: found, into: []), issue: issue)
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

    // Scope executable lookup to a single task so tests can exercise setup and restore offline.
    @TaskLocal static var defaultMuseExecutable: @Sendable () -> String? = {
        ProbeUtilities.findExecutable(named: "muse")
    }

    // A display email can be shared by two organizations. Identify the actual source.
    static func sourceIdentity(_ profile: AccountProfile) -> AuthSource {
        func normalized(_ path: String) -> String {
            let url = URL(fileURLWithPath: ProbeUtilities.expandPath(path)).standardizedFileURL
            return profile.provider == .muse ? url.resolvingSymlinksInPath().path : url.path
        }
        switch profile.authSource {
        case .autoDetect where profile.provider == .muse:
            return .customDirectory(path: normalized(profile.provider.defaultConfigDirectory))
        case .customDirectory(let path):
            let resolved = normalized(path)
            if profile.provider != .muse, profile.provider != .antigravity, resolved == profile.provider.defaultConfigDirectory {
                return .autoDetect
            }
            return .customDirectory(path: resolved)
        case .cliProfile(let executable, let environment) where profile.provider == .muse:
            let home = normalized(environment["MUSE_HOME"] ?? profile.provider.defaultConfigDirectory)
            // A directory-only scan never searches the host for an executable.
            if let executable, !executable.isEmpty {
                let binary = normalized(executable)
                if binary != defaultMuseExecutable().map(normalized) {
                    return .cliProfile(executablePath: binary, environment: ["MUSE_HOME": home])
                }
            }
            return .customDirectory(path: home)
        case .multiAccountFile(let path, let key):
            return .multiAccountFile(path: normalized(path), accountKey: key)
        default: return profile.authSource
        }
    }

    private static func matchingDotDirectories(
        in entries: [URL],
        provider: ProviderKind,
        requiredFile: String?,
        inaccessible: inout Set<ProviderKind>
    ) -> [URL] {
        let prefix = "." + provider.rawValue
        // Check metadata and permissions without opening account files. A missing
        // file is normal on a new profile, but a denied lookup leaves the scan incomplete.
        func accessible(_ path: String, directory: Bool) -> Bool {
            var info = stat()
            if stat(path, &info) == 0 {
                guard info.st_mode & S_IFMT == (directory ? S_IFDIR : S_IFREG) else { return false }
                if access(path, directory ? R_OK | X_OK : R_OK) == 0 { return true }
            }
            if errno != ENOENT && errno != ENOTDIR { inaccessible.insert(provider) }
            return false
        }
        return entries.filter { url in
            let name = url.lastPathComponent
            guard name == prefix || name.hasPrefix("\(prefix)-") || name.hasPrefix("\(prefix)_") else {
                return false
            }
            guard accessible(url.path, directory: true) else { return false }
            if let requiredFile {
                return accessible(url.appendingPathComponent(requiredFile).path, directory: false)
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

    private static func discoverAntigravityAccounts(
        atPath path: String, read: (URL) throws -> Data
    ) -> ([String], Issue?) {
        let data: Data
        do {
            data = try read(URL(fileURLWithPath: path))
        } catch CocoaError.fileReadNoSuchFile {
            return ([], nil)
        } catch {
            return ([], .cockpitAccess)
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return ([], .cockpitFormat)
        }
        func hasToken(_ entry: [String: Any]) -> Bool {
            let nested = entry["token"] as? [String: Any]
            return [entry["access_token"], entry["accessToken"], nested?["access_token"], nested?["accessToken"]]
                .contains { ProbeCredentials.bearer($0 as? String) != nil }
        }
        func identifier(_ entry: [String: Any]) -> String? {
            [entry["email"], entry["id"]].compactMap { $0 as? String }.first { !$0.isEmpty }
        }
        if let value = root["accounts"] {
            guard let accounts = value as? [[String: Any]] else { return ([], .cockpitFormat) }
            let keys = accounts.filter(hasToken).compactMap(identifier)
            return (keys, keys.count == accounts.count ? nil : .cockpitFormat)
        }
        if hasToken(root) { return ([identifier(root) ?? "Default"], nil) }
        let keys = root.compactMap { key, value -> String? in
            guard let entry = value as? [String: Any], hasToken(entry), !key.isEmpty else { return nil }
            return key
        }.sorted()
        let skipped = root.keys.contains { $0 != "metadata" && $0 != "version" && !keys.contains($0) }
        return (keys, skipped ? .cockpitFormat : nil)
    }

    private static func shortDisplayIdentifier(_ identifier: String) -> String {
        if let atIndex = identifier.firstIndex(of: "@") {
            return String(identifier[..<atIndex])
        }
        return identifier
    }
}
