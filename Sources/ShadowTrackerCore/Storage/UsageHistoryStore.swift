import Foundation

// Keep the existing ISO-8601 fields readable by older clients. Only the
// fractional part is additional, so it can never override a repaired date.
private extension Date {
    var observationFraction: TimeInterval? {
        let seconds = timeIntervalSinceReferenceDate
        let fraction = seconds - floor(seconds)
        return fraction > 0 ? fraction : nil
    }

    func restoringFraction(_ fraction: TimeInterval?) -> Date {
        guard let fraction, (0..<1).contains(fraction), observationFraction == nil else { return self }
        return addingTimeInterval(fraction)
    }
}

/// Persists latest snapshots (stale-while-revalidate cache) and 48-hour sparkline samples.
public final class UsageHistoryStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let cacheURL: URL
    private let historyURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    // A connection change spans both files. Other store instances in this
    // process must wait until the profile commit or rollback finishes.
    private static let transactionLock = NSRecursiveLock()
    private var lock: NSRecursiveLock { Self.transactionLock }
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

        init(readings: [UsageSnapshot]) {
            format = 2
            self.readings = readings.map { reading in
                var stored = reading
                stored.observationFraction = reading.fetchedAt.observationFraction
                for (index, window) in reading.windows.enumerated() {
                    if let fraction = window.resetsAt?.observationFraction {
                        stored.windows[index].resetFraction = fraction
                    }
                }
                return stored
            }
        }
    }

    func readCachedSnapshots(repair: Bool = true) throws -> [UUID: UsageSnapshot] {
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
        for var reading in safe {
            reading.fetchedAt = reading.fetchedAt.restoringFraction(reading.observationFraction)
            reading.observationFraction = nil
            for (index, window) in reading.windows.enumerated() {
                if let fraction = window.resetFraction {
                    reading.windows[index].resetsAt = window.resetsAt?.restoringFraction(fraction)
                    reading.windows[index].resetFraction = nil
                }
            }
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
        if repair && (legacy || unique.count != safe.count) {
            try writeLocked(SnapshotCache(readings: Array(unique.values)), at: cacheURL)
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
        write(SnapshotCache(readings: Array(snapshots.values)), at: cacheURL)
    }

    public func loadHistory() -> [UUID: [UsageSample]] {
        (try? readHistory()) ?? [:]
    }

    func readHistory(repair: Bool = true) throws -> [UUID: [UsageSample]] {
        lock.lock()
        defer { lock.unlock() }
        let raw = try read([String: [UsageSample]].self, at: historyURL) ?? [:]
        let cutoff = Date().addingTimeInterval(-48 * 3600)
        var result: [UUID: [UsageSample]] = [:]
        var needsRepair = false
        for (key, samples) in raw {
            guard let id = UUID(uuidString: key) else { needsRepair = true; continue }
            let recent = samples.compactMap { sample -> UsageSample? in
                var point = sample
                point.timestamp = point.timestamp.restoringFraction(point.observationFraction)
                point.observationFraction = nil
                return point.timestamp >= cutoff ? point : nil
            }
            if !recent.isEmpty { result[id] = Array(recent.suffix(144)) }
            if key != id.uuidString || recent.count != samples.count || recent.count > 144 { needsRepair = true }
        }
        if repair && (needsRepair || result.count != raw.count) {
            try writeLocked(Self.keyed(result), at: historyURL)
        }
        return result
    }

    struct Revision: Equatable {
        let cache: StoreRevision?
        let history: StoreRevision?
    }

    var revision: Revision {
        Revision(cache: StoreRevision(cacheURL), history: StoreRevision(historyURL))
    }

    func withReadingTransaction(_ operation: () throws -> Void) rethrows {
        lock.lock()
        defer { lock.unlock() }
        try operation()
    }

    func currentMaps() throws -> ReadingMaps {
        try ReadingMaps(cache: readCachedSnapshots(repair: false), history: readHistory(repair: false))
    }

    struct ReadingMaps {
        var cache: [UUID: UsageSnapshot]
        var history: [UUID: [UsageSample]]
    }

    struct RollbackFailure: Error {}

    /// Change only the replaced row. A failed profile commit restores the exact
    /// previous file contents, including the absence of either file.
    func replaceReadings(for id: UUID,
                         retaining: (UsageSnapshot?, [UsageSample]?) -> [UsageSample]?,
                         commit: () -> Bool) throws -> ReadingMaps? {
        lock.lock()
        defer { lock.unlock() }
        var disk = try currentMaps()
        let cacheBytes = try originalBytes(cacheURL)
        let historyBytes = try originalBytes(historyURL)
        let old = disk.cache.removeValue(forKey: id)
        disk.history[id] = retaining(old, disk.history[id])

        let cacheSaved = saveCachedSnapshots(disk.cache)
        let historySaved = cacheSaved && saveHistory(disk.history)
        if historySaved && commit() { return disk }

        let restoredCache = restore(cacheBytes, at: cacheURL)
        let restoredHistory = !cacheSaved || restore(historyBytes, at: historyURL)
        guard restoredCache && restoredHistory else { throw RollbackFailure() }
        guard historySaved else { throw CocoaError(.fileWriteUnknown) }
        return nil
    }

    private func originalBytes(_ url: URL) throws -> Data? {
        do { return try Data(contentsOf: url) }
        catch CocoaError.fileReadNoSuchFile { return nil }
    }

    private func restore(_ original: Data?, at url: URL) -> Bool {
        do {
            guard try originalBytes(url) != original else { return true }
            if let original {
                try original.write(to: url, options: .atomic)
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            } else {
                try FileManager.default.removeItem(at: url)
            }
            return true
        } catch { return false }
    }

    public func recordSample(
        accountID: UUID,
        usedPercent: Double,
        paceZone: PaceZone,
        now: Date = Date(),
        into history: inout [UUID: [UsageSample]],
        persist: Bool = true,
        seriesSource: Data? = nil,
        seriesIdentity: Data? = nil,
        windowUsage: [String: Double]? = nil,
        windowResets: [String: TimeInterval]? = nil
    ) {
        let cutoff = now.addingTimeInterval(-48 * 3600)
        var series = history[accountID] ?? []
        series.removeAll { $0.timestamp < cutoff }
        var sample = UsageSample(timestamp: now, primaryUsedPercent: usedPercent, paceZone: paceZone)
        sample.seriesSource = seriesSource
        sample.seriesIdentity = seriesIdentity
        sample.windowUsage = windowUsage
        sample.windowResets = windowResets
        if let last = series.indices.last {
            series[last].seriesSource = nil
            series[last].seriesIdentity = nil
            series[last].windowUsage = nil
            series[last].windowResets = nil
            series[last].windowResetsAreRounded = nil
        }
        // Keep the newest reading in each 20-minute interval. Rolling the last
        // timestamp forward every minute used to erase long stretches of steady use.
        if let last = series.last, last.bucket == sample.bucket {
            series[series.count - 1] = sample
        } else {
            series.append(sample)
        }
        if series.count > 144 { series.removeFirst(series.count - 144) }
        history[accountID] = series
        if persist { saveHistory(history) }
    }

    @discardableResult
    public func saveHistory(_ history: [UUID: [UsageSample]]) -> Bool {
        guard write(Self.keyed(history), at: historyURL) else { return false }
        didSaveHistory?()
        return true
    }

    private static func keyed(_ history: [UUID: [UsageSample]]) -> [String: [UsageSample]] {
        // Only the newest point participates in a concurrent merge. Earlier
        // points occupy distinct twenty-minute buckets.
        Dictionary(uniqueKeysWithValues: history.map { id, series in
            var stored = series
            if let last = stored.indices.last, let fraction = stored[last].timestamp.observationFraction {
                stored[last].observationFraction = fraction
            }
            return (id.uuidString, stored)
        })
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
