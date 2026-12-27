import Foundation

/// Persists multi-account profiles and user settings atomically to Application Support.
public final class ProfileStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let appOwnedDirectory: Bool
    private let profilesURL: URL
    private let settingsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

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

    private func existingProfiles() throws -> [AccountProfile] {
        let profiles = try read([AccountProfile].self, at: profilesURL) ?? []
        guard Set(profiles.map(\.id)).count == profiles.count else { throw CocoaError(.fileReadCorruptFile) }
        return profiles
    }

    public func saveProfiles(_ profiles: [AccountProfile]) throws {
        lock.lock()
        defer { lock.unlock() }
        // Never overwrite an unreadable file with the empty first-launch fallback.
        _ = try existingProfiles()
        guard Set(profiles.map(\.id)).count == profiles.count else { throw CocoaError(.fileWriteInvalidFileName) }
        try write(profiles, at: profilesURL)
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
