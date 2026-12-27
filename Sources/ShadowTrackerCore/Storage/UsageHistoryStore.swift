import Foundation

/// Persists latest snapshots (stale-while-revalidate cache) and 48-hour sparkline samples.
public final class UsageHistoryStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let cacheURL: URL
    private let historyURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let lock = NSLock()
    private let didSaveHistory: (@Sendable () -> Void)?

    public convenience init(baseDirectory: URL? = nil) {
        self.init(baseDirectory: baseDirectory, didSaveHistory: nil)
    }

    init(baseDirectory: URL?, didSaveHistory: (@Sendable () -> Void)?) {
        self.didSaveHistory = didSaveHistory
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
            self.baseDirectory = appSupport.appendingPathComponent("ShadowTracker", isDirectory: true)
        }
        self.cacheURL = self.baseDirectory.appendingPathComponent("snapshot_cache.json")
        self.historyURL = self.baseDirectory.appendingPathComponent("history_48h.json")

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    public func loadCachedSnapshots() -> [UUID: UsageSnapshot] {
        (try? readCachedSnapshots()) ?? [:]
    }

    private struct SnapshotCache: Codable {
        let format: Int
        let readings: [UsageSnapshot]
    }

    func readCachedSnapshots() throws -> [UUID: UsageSnapshot] {
        lock.lock()
        defer { lock.unlock() }
        let data: Data
        do { data = try Data(contentsOf: cacheURL) }
        catch CocoaError.fileReadNoSuchFile { return [:] }
        let safe: [UsageSnapshot]
        let legacy: Bool
        if let cache = try? decoder.decode(SnapshotCache.self, from: data) {
            guard cache.format == 2 else { throw CocoaError(.fileReadCorruptFile) }
            safe = cache.readings
            legacy = false
        } else {
            safe = try decoder.decode([UsageSnapshot].self, from: data).map(Self.redacted)
            legacy = true
        }
        var unique = [UUID: UsageSnapshot]()
        var ambiguous = Set<UUID>()
        for reading in safe {
            let id = reading.accountID
            if let previous = unique[id] {
                if reading.fetchedAt < previous.fetchedAt { continue }
                if reading.fetchedAt == previous.fetchedAt {
                    if reading != previous { ambiguous.insert(id) }
                    continue
                }
            }
            ambiguous.remove(id)
            unique[id] = reading
        }
        // Equally recent, conflicting values cannot establish a current quota.
        for id in ambiguous { unique[id] = nil }
        if legacy || unique.count != safe.count {
            try writeLocked(SnapshotCache(format: 2, readings: Array(unique.values)), at: cacheURL)
        }
        return unique
    }

    // Old versions stored raw HTTP and CLI diagnostics. Keep the state and
    // timestamp but never trust an old message as displayable text.
    private static func redacted(_ value: UsageSnapshot) -> UsageSnapshot {
        var result = value
        switch value.state {
        case .authRequired: result.state = .authRequired(message: "Check this account’s connection.")
        case .error: result.state = .error(message: "The last usage check failed. Try refreshing.")
        case .localOnly:
            result.state = .localOnly(reason: "Waiting for a current reading.")
            if value.provider == .codex { result.windows = [] }
        case .ok: break
        }
        return result
    }

    @discardableResult
    public func saveCachedSnapshots(_ snapshots: [UUID: UsageSnapshot]) -> Bool {
        write(SnapshotCache(format: 2, readings: Array(snapshots.values)), at: cacheURL)
    }

    public func loadHistory() -> [UUID: [UsageSample]] {
        (try? readHistory()) ?? [:]
    }

    func readHistory() throws -> [UUID: [UsageSample]] {
        lock.lock()
        defer { lock.unlock() }
        let raw = try read([String: [UsageSample]].self, at: historyURL) ?? [:]
        let cutoff = Date().addingTimeInterval(-48 * 3600)
        var result: [UUID: [UsageSample]] = [:]
        for (key, samples) in raw {
            if let id = UUID(uuidString: key) {
                let recent = samples.filter { $0.timestamp >= cutoff }
                if !recent.isEmpty { result[id] = Array(recent.suffix(144)) }
            }
        }
        let filtered = Self.keyed(result)
        if filtered != raw { try writeLocked(filtered, at: historyURL) }
        return result
    }

    public func recordSample(
        accountID: UUID,
        usedPercent: Double,
        paceZone: PaceZone,
        now: Date = Date(),
        into history: inout [UUID: [UsageSample]],
        persist: Bool = true
    ) {
        let cutoff = now.addingTimeInterval(-48 * 3600)
        var series = (history[accountID] ?? []).filter { $0.timestamp >= cutoff }
        let sample = UsageSample(timestamp: now, primaryUsedPercent: usedPercent, paceZone: paceZone)
        // Keep the newest reading in each 20-minute interval. Rolling the last
        // timestamp forward every minute used to erase long stretches of steady use.
        if let last = series.last, last.bucket == sample.bucket {
            series[series.count - 1] = sample
        } else {
            series.append(sample)
        }
        history[accountID] = Array(series.suffix(144))
        if persist { saveHistory(history) }
    }

    @discardableResult
    public func saveHistory(_ history: [UUID: [UsageSample]]) -> Bool {
        guard write(Self.keyed(history), at: historyURL) else { return false }
        didSaveHistory?()
        return true
    }

    private static func keyed(_ history: [UUID: [UsageSample]]) -> [String: [UsageSample]] {
        Dictionary(uniqueKeysWithValues: history.map { ($0.key.uuidString, $0.value) })
    }

    private func read<T: Decodable>(_ type: T.Type, at url: URL) throws -> T? {
        do {
            return try decoder.decode(type, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    private func write<T: Encodable>(_ value: T, at url: URL) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        do {
            try writeLocked(value, at: url)
            return true
        } catch {
            return false
        }
    }

    private func writeLocked<T: Encodable>(_ value: T, at url: URL) throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try encoder.encode(value).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
