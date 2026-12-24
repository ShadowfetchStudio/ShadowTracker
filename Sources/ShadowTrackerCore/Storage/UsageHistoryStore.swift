import Foundation

/// Persists latest snapshots (stale-while-revalidate cache) and 48-hour sparkline samples.
public final class UsageHistoryStore: @unchecked Sendable {
    public let baseDirectory: URL
    private let cacheURL: URL
    private let historyURL: URL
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
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: cacheURL),
              let array = try? decoder.decode([UsageSnapshot].self, from: data) else {
            return [:]
        }
        return Dictionary(uniqueKeysWithValues: array.map { ($0.accountID, $0) })
    }

    public func saveCachedSnapshots(_ snapshots: [UUID: UsageSnapshot]) {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        let array = Array(snapshots.values)
        if let data = try? encoder.encode(array) {
            try? data.write(to: cacheURL, options: .atomic)
        }
    }

    public func loadHistory() -> [UUID: [UsageSample]] {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? Data(contentsOf: historyURL),
              let raw = try? decoder.decode([String: [UsageSample]].self, from: data) else {
            return [:]
        }
        var result: [UUID: [UsageSample]] = [:]
        for (key, samples) in raw {
            if let id = UUID(uuidString: key) {
                result[id] = samples
            }
        }
        return result
    }

    public func recordSample(
        accountID: UUID,
        usedPercent: Double,
        paceZone: PaceZone,
        now: Date = Date(),
        into history: inout [UUID: [UsageSample]]
    ) {
        let cutoff = now.addingTimeInterval(-48 * 3600)
        var series = (history[accountID] ?? []).filter { $0.timestamp >= cutoff }

        // Avoid flooding history if last sample is < 5 minutes old and nearly identical.
        if let last = series.last,
           now.timeIntervalSince(last.timestamp) < 300,
           abs(last.primaryUsedPercent - usedPercent) < 0.5 {
            series[series.count - 1] = UsageSample(timestamp: now, primaryUsedPercent: usedPercent, paceZone: paceZone)
        } else {
            series.append(UsageSample(timestamp: now, primaryUsedPercent: usedPercent, paceZone: paceZone))
        }

        // Cap at 144 samples (~every 20m over 48h).
        if series.count > 144 {
            series = Array(series.suffix(144))
        }
        history[accountID] = series
        saveHistory(history)
    }

    public func saveHistory(_ history: [UUID: [UsageSample]]) {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        var keyed: [String: [UsageSample]] = [:]
        for (id, samples) in history {
            keyed[id.uuidString] = samples
        }
        if let data = try? encoder.encode(keyed) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }
}
