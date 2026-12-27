import Foundation

/// Persists multi-account profiles and user settings atomically to Application Support.
public final class ProfileStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let appOwnedDirectory: Bool
    private let profilesURL: URL
    private let settingsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSRecursiveLock()

    public init(baseDirectory: URL? = nil) {
        appOwnedDirectory = baseDirectory == nil
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
            self.baseDirectory = appSupport.appendingPathComponent("ShadowTracker", isDirectory: true)
        }
        self.profilesURL = self.baseDirectory.appendingPathComponent("accounts.json")
        self.settingsURL = self.baseDirectory.appendingPathComponent("settings.json")

        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    public func loadProfiles() -> [AccountProfile] {
        (try? readProfiles()) ?? []
    }

    func readProfiles() throws -> [AccountProfile] {
        lock.lock()
        defer { lock.unlock() }
        return try existingProfiles().sorted { ($0.sortOrder, $0.label) < ($1.sortOrder, $1.label) }
    }

    private static func ownedKey(_ profile: AccountProfile) -> String? {
        switch profile.authSource {
        case .manualToken(let key), .webSession(let key): return key.isEmpty ? nil : key
        default: return nil
        }
    }

    private func validate(_ profiles: [AccountProfile]) throws {
        var ids = Set<UUID>()
        var owners: [AuthSource: ProviderKind] = [:]
        for profile in profiles {
            guard ids.insert(profile.id).inserted else { throw CocoaError(.fileReadCorruptFile) }
            let reference: AuthSource
            if let key = Self.ownedKey(profile) {
                // Both credential types live in the same Keychain service.
                reference = .keychain(service: KeychainHelper.shadowTrackerService, account: key)
            } else if case .keychain(let service, _) = profile.authSource {
                guard service != KeychainHelper.shadowTrackerService else { throw CocoaError(.fileReadCorruptFile) }
                reference = profile.authSource
            } else {
                continue
            }
            if let owner = owners[reference], owner != profile.provider { throw CocoaError(.fileReadCorruptFile) }
            owners[reference] = profile.provider
        }
    }

    private func existingProfiles(requireFile: Bool = false) throws -> [AccountProfile] {
        guard let profiles = try read([AccountProfile].self, at: profilesURL) else {
            if requireFile { throw CocoaError(.fileReadNoSuchFile) }
            return []
        }
        try validate(profiles)
        return profiles
    }

    // This write-ahead record contains opaque ShadowTracker item names and account
    // IDs only. There is no provider service name, token, email, or session data.
    private struct Cleanup: Codable, Equatable {
        var keys = Set<String>()
        var removed = Set<UUID>()
        var isEmpty: Bool { keys.isEmpty && removed.isEmpty }
    }

    private var cleanupURL: URL { baseDirectory.appendingPathComponent("pending_cleanup.json") }

    public func saveProfiles(_ profiles: [AccountProfile]) throws {
        try saveProfiles(profiles, retiring: nil)
    }

    func saveProfiles(_ profiles: [AccountProfile], retiring: AccountProfile?, expected: [AccountProfile]? = nil) throws {
        lock.lock()
        defer { lock.unlock() }
        let pending = try read(Cleanup.self, at: cleanupURL) ?? Cleanup()
        let previous = try existingProfiles(requireFile: retiring != nil || !pending.isEmpty)
        try validate(profiles)
        if let expected {
            // Refuse stale edits that would drop another window's new reference.
            let byID = Dictionary(uniqueKeysWithValues: previous.map { ($0.id, $0) })
            guard previous.count == expected.count, expected.allSatisfy({
                byID[$0.id]?.provider == $0.provider && byID[$0.id]?.authSource == $0.authSource
            }) else { throw CocoaError(.fileWriteUnknown) }
        }
        if let retiring {
            guard previous.contains(where: { $0.id == retiring.id && $0.authSource == retiring.authSource }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            var next = pending
            if let key = Self.ownedKey(retiring), !profiles.contains(where: { Self.ownedKey($0) == key }) {
                next.keys.insert(key)
            }
            if !profiles.contains(where: { $0.id == retiring.id }) { next.removed.insert(retiring.id) }
            if next != pending { try write(next, at: cleanupURL) }
        }
        // A crash before this write leaves the old references live. Recovery must
        // consult this file again before acting on any pending entry.
        try write(profiles, at: profilesURL)
    }

    func retryCleanup(history: UsageHistoryStore, deleteToken: (String) -> Bool) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard let pending = try read(Cleanup.self, at: cleanupURL), !pending.isEmpty else { return true }
        let saved = try existingProfiles(requireFile: true)
        let live = Set(saved.compactMap(Self.ownedKey))
        var next = Cleanup()
        for key in pending.keys where !key.isEmpty && !live.contains(key) {
            if !deleteToken(key) { next.keys.insert(key) }
        }

        let removed = pending.removed.subtracting(saved.map(\.id))
        if !removed.isEmpty {
            // Read each file independently. An unreadable cache must never make us
            // overwrite the unrelated profiles in it with an empty fallback.
            if var cached = try? history.readCachedSnapshots() {
                let count = cached.count
                for id in removed { cached.removeValue(forKey: id) }
                if cached.count != count && !history.saveCachedSnapshots(cached) { next.removed = removed }
            } else { next.removed = removed }
            if var series = try? history.readHistory() {
                let count = series.count
                for id in removed { series.removeValue(forKey: id) }
                if series.count != count && !history.saveHistory(series) { next.removed = removed }
            } else { next.removed = removed }
        }
        if next != pending { try write(next, at: cleanupURL) }
        return next.isEmpty
    }

    public func loadSettings() -> AppSettings {
        (try? readSettings()) ?? AppSettings()
    }

    func readSettings() throws -> AppSettings {
        lock.lock()
        defer { lock.unlock() }
        return try read(AppSettings.self, at: settingsURL) ?? AppSettings()
    }

    public func saveSettings(_ settings: AppSettings) throws {
        lock.lock()
        defer { lock.unlock() }
        _ = try read(AppSettings.self, at: settingsURL)
        try write(settings, at: settingsURL)
    }

    private func read<T: Decodable>(_ type: T.Type, at url: URL) throws -> T? {
        do {
            return try decoder.decode(type, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    private func write<T: Encodable>(_ value: T, at url: URL) throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        if appOwnedDirectory {
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: baseDirectory.path)
        }
        try encoder.encode(value).write(to: url, options: .atomic)
    }
}
