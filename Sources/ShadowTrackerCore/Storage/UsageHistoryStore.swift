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
        (try? readCachedSnapshots()) ?? [:]
    }

    func readCachedSnapshots() throws -> [UUID: UsageSnapshot] {
        lock.lock()
        defer { lock.unlock() }
        let array = try read([UsageSnapshot].self, at: cacheURL) ?? []
        // An interrupted migration or duplicate entry must not crash launch.
        return Dictionary(array.map { ($0.accountID, $0) }, uniquingKeysWith: {
            $0.fetchedAt >= $1.fetchedAt ? $0 : $1
        })
    }

    @discardableResult
    public func saveCachedSnapshots(_ snapshots: [UUID: UsageSnapshot]) -> Bool {
        write(Array(snapshots.values), at: cacheURL)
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
        let bucket: (Date) -> Double = { floor($0.timeIntervalSince1970 / 1200) }
        if let last = series.last, bucket(last.timestamp) == bucket(now) {
            series[series.count - 1] = sample
        } else {
            series.append(sample)
        }
        history[accountID] = Array(series.suffix(144))
        if persist { saveHistory(history) }
    }

    @discardableResult
    public func saveHistory(_ history: [UUID: [UsageSample]]) -> Bool {
        let keyed = Dictionary(uniqueKeysWithValues: history.map { ($0.key.uuidString, $0.value) })
        return write(keyed, at: historyURL)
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
            try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            try encoder.encode(value).write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
