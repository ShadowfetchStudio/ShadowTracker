import Darwin
import Foundation

// Atomic writes change the inode. Include time and size to catch in-place
// repairs as well. Never treat a failed stat as a confirmed unchanged file.
struct StoreRevision: Equatable {
    let device: dev_t
    let inode: ino_t
    let size: off_t
    let seconds: Int
    let nanoseconds: Int

    init?(_ url: URL) {
        var info = stat()
        guard fstatat(AT_FDCWD, url.path, &info, 0) == 0 else { return nil }
        device = info.st_dev
        inode = info.st_ino
        size = info.st_size
        seconds = info.st_ctimespec.tv_sec
        nanoseconds = info.st_ctimespec.tv_nsec
    }
}

/// Persists multi-account profiles and user settings atomically to Application Support.
public final class ProfileStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let appOwnedDirectory: Bool
    private let profilesURL: URL
    private var observed: (revision: StoreRevision?, profiles: [AccountProfile])?
    private let settingsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    // Store instances in other windows must leave active Keychain writes alone.
    // Only synchronous journal operations hold this lock, never the async write.
    private final class Journal: @unchecked Sendable {
        let lock = NSRecursiveLock()
        var active = Set<String>()
    }

    private static let journal = Journal()
    private var lock: NSRecursiveLock { Self.journal.lock }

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
        try readProfileSnapshot().ordered
    }

    // The first edit may normalize legacy sort indices, pins and duplicate
    // connections. Compare against the original file before those changes.
    func readProfileSnapshot() throws -> (stored: [AccountProfile], ordered: [AccountProfile]) {
        lock.lock()
        defer { lock.unlock() }
        let revision = StoreRevision(profilesURL)
        let stored = try existingProfiles()
        observed = (revision, stored)
        return (stored, stored.sorted { ($0.sortOrder, $0.label) < ($1.sortOrder, $1.label) })
    }

    struct Conflict: Error {}

    // Metadata-only edits do not change which connections may supply a poll.
    // Retain the stricter, exact-array comparison for edits to the profiles.
    func withMatchingConnections(_ expected: [AccountProfile], _ write: () throws -> Void) throws {
        lock.lock()
        defer { lock.unlock() }
        let revision = StoreRevision(profilesURL)
        if revision == nil || observed?.revision != revision {
            observed = (revision, try existingProfiles(requireFile: !expected.isEmpty))
        }
        guard let current = observed?.profiles else { throw Conflict() }
        if current != expected {
            let byID = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })
            guard current.count == expected.count, expected.allSatisfy({ row in
                guard let saved = byID[row.id] else { return false }
                return saved.provider == row.provider && saved.authSource == row.authSource
                    && saved.accountIdentifier == row.accountIdentifier && saved.isEnabled == row.isEnabled
            }) else { throw Conflict() }
        }
        try write()
    }

    // Keep the check and the reading/profile commit under one lock. saveProfiles
    // also rechecks the exact list when it promotes the replacement.
    func withCurrentProfiles<T>(_ expected: [AccountProfile], _ operation: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        guard try existingProfiles(requireFile: true) == expected else { throw Conflict() }
        _ = try read(Cleanup.self, at: cleanupURL)
        return try operation()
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

    struct StagedKey {
        fileprivate let name: String
        // An editor can outlive damage to the store. A newly generated item
        // can be rolled back immediately if those exact bytes never changed.
        // Restart cleanup always requires a valid profile list.
        fileprivate let damagedBeforeWrite: Data?
    }

    func stageCredential(_ key: String, allowEmpty: Bool) throws -> StagedKey {
        lock.lock()
        defer { lock.unlock() }
        var pending = try read(Cleanup.self, at: cleanupURL) ?? Cleanup()
        guard !key.isEmpty, !pending.keys.contains(key), !Self.journal.active.contains(key) else {
            throw CocoaError(.fileWriteUnknown)
        }
        var damaged: Data?
        do {
            if let saved = try read([AccountProfile].self, at: profilesURL) {
                try validate(saved)
                guard !saved.contains(where: { Self.ownedKey($0) == key }) else {
                    throw CocoaError(.fileWriteUnknown)
                }
            } else {
                // First connection needs a durable empty list so a crash after
                // Keychain succeeds is distinguishable from missing account data.
                guard allowEmpty, pending.isEmpty else { throw CocoaError(.fileReadNoSuchFile) }
                try write([AccountProfile](), at: profilesURL)
            }
        } catch is DecodingError {
            guard !allowEmpty else { throw CocoaError(.fileReadCorruptFile) }
            damaged = try Data(contentsOf: profilesURL)
        }
        pending.keys.insert(key)
        try write(pending, at: cleanupURL)
        Self.journal.active.insert(key)
        return StagedKey(name: key, damagedBeforeWrite: damaged)
    }

    func finishCredential(_ stage: StagedKey, rollback: ((String) -> Bool)?) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        let key = stage.name
        guard Self.journal.active.remove(key) != nil else { throw CocoaError(.fileWriteUnknown) }
        guard var pending = try read(Cleanup.self, at: cleanupURL), pending.keys.contains(key) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        if let rollback {
            let live: Bool
            do {
                live = try existingProfiles(requireFile: true).contains { Self.ownedKey($0) == key }
            } catch is DecodingError {
                guard let original = stage.damagedBeforeWrite,
                      try Data(contentsOf: profilesURL) == original else { return false }
                live = false
            }
            if !live && !rollback(key) { return false }
        }
        pending.keys.remove(key)
        try write(pending, at: cleanupURL)
        return true
    }

    public func saveProfiles(_ profiles: [AccountProfile]) throws {
        try saveProfiles(profiles, retiring: nil)
    }

    func saveProfiles(_ profiles: [AccountProfile], retiring: AccountProfile?, expected: [AccountProfile]? = nil) throws {
        lock.lock()
        defer { lock.unlock() }
        let pending = try read(Cleanup.self, at: cleanupURL) ?? Cleanup()
        let previous = try existingProfiles(requireFile: retiring != nil || !pending.isEmpty)
        try validate(profiles)
        if let expected, previous != expected { throw Conflict() }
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
        observed = (StoreRevision(profilesURL), profiles)
    }

    func retryCleanup(history: UsageHistoryStore, deleteToken: (String) -> Bool) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard let pending = try read(Cleanup.self, at: cleanupURL), !pending.isEmpty else { return true }
        let saved = try existingProfiles(requireFile: true)
        let live = Set(saved.compactMap(Self.ownedKey))
        // An in-flight transaction owns its journal entry until it finishes.
        // A different window can still clean up unrelated retired credentials.
        let active = pending.keys.intersection(Self.journal.active)
        var next = Cleanup(keys: active)
        for key in pending.keys.subtracting(active) where !key.isEmpty && !live.contains(key) {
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
        return next.removed.isEmpty && next.keys == active
    }

    // Use only if a recovered reading could not bind its owner in accounts.json.
    // This fallback contains no credentials. Remove entries on repair or removal.
    private var ownersURL: URL { baseDirectory.appendingPathComponent("pending_owners.json") }

    // A retry must never undo a rename, reordering or credential replacement
    // that reached disk while the profile list was unavailable.
    func bindOwners(_ resolved: [AccountProfile], replacing original: [AccountProfile],
                    updating expected: inout [AccountProfile]) throws {
        lock.lock()
        defer { lock.unlock() }
        var disk = try existingProfiles(requireFile: true)
        let previous = Dictionary(uniqueKeysWithValues: original.map { ($0.id, $0) })
        var advanced = expected
        for account in resolved where previous[account.id]?.accountIdentifier != account.accountIdentifier {
            guard let baseline = advanced.firstIndex(where: { $0.id == account.id }),
                  let index = disk.firstIndex(where: { $0.id == account.id }),
                  disk[index].provider == account.provider, disk[index].authSource == account.authSource,
                  disk[index].accountIdentifier == previous[account.id]?.accountIdentifier else {
                throw CocoaError(.fileWriteUnknown)
            }
            disk[index].accountIdentifier = account.accountIdentifier
            advanced[baseline].accountIdentifier = account.accountIdentifier
        }
        try saveProfiles(disk)
        // Accept only our own changes. An independent rename, reorder or other
        // repair preserved on disk must still conflict with a stale editor.
        expected = advanced
    }

    func readPendingOwners() throws -> [UUID: UsageSample.RecoveryOwner] {
        lock.lock()
        defer { lock.unlock() }
        return try read([UUID: UsageSample.RecoveryOwner].self, at: ownersURL) ?? [:]
    }

    func savePendingOwners(_ owners: [UUID: UsageSample.RecoveryOwner]) throws {
        lock.lock()
        defer { lock.unlock() }
        if !owners.isEmpty {
            try write(owners, at: ownersURL)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: ownersURL.path)
        } else {
            do { try FileManager.default.removeItem(at: ownersURL) }
            catch CocoaError.fileNoSuchFile {}
        }
    }

    public func loadSettings() -> AppSettings {
        (try? readSettings()) ?? AppSettings()
    }

    func readSettings() throws -> AppSettings {
        lock.lock()
        defer { lock.unlock() }
        var settings = try read(AppSettings.self, at: settingsURL) ?? AppSettings()
        settings.refreshIntervalSeconds = settings.pollingInterval
        return settings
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
