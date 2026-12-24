import Foundation

/// Persists multi-account profiles and user settings atomically to Application Support.
public final class ProfileStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let profilesURL: URL
    private let settingsURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()

    public init(baseDirectory: URL? = nil) {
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
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: profilesURL),
              let profiles = try? decoder.decode([AccountProfile].self, from: data) else {
            return []
        }
        return profiles.sorted { ($0.sortOrder, $0.label) < ($1.sortOrder, $1.label) }
    }

    public func saveProfiles(_ profiles: [AccountProfile]) throws {
        lock.lock()
        defer { lock.unlock() }
        try ensureDirectory()
        let data = try encoder.encode(profiles)
        try data.write(to: profilesURL, options: .atomic)
    }

    public func loadSettings() -> AppSettings {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: settingsURL),
              let settings = try? decoder.decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return settings
    }

    public func saveSettings(_ settings: AppSettings) throws {
        lock.lock()
        defer { lock.unlock() }
        try ensureDirectory()
        let data = try encoder.encode(settings)
        try data.write(to: settingsURL, options: .atomic)
    }

    private func ensureDirectory() throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }
}
