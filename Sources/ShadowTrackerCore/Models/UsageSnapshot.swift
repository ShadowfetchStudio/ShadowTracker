import Foundation

/// Pace health relative to elapsed time in a quota window.
public enum PaceZone: String, Codable, Sendable, Comparable {
    case healthy
    case warning
    case critical

    private var rank: Int {
        switch self {
        case .healthy: return 0
        case .warning: return 1
        case .critical: return 2
        }
    }

    public static func < (lhs: PaceZone, rhs: PaceZone) -> Bool {
        lhs.rank < rhs.rank
    }
}

/// A single rate-limit or allowance window (e.g., 5-Hour Session, 7-Day Weekly, Gemini Pool).
public struct QuotaWindow: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var title: String
    /// Percentage used in [0, 100].
    public var usedPercent: Double
    /// Total duration of this window in seconds (e.g., 18_000 for 5h, 604_800 for 7d).
    public var windowDurationSeconds: TimeInterval?
    /// Exact reset timestamp if reported by the provider.
    public var resetsAt: Date?
    // Stored only when the cache's ISO date would lose reset precision.
    var resetFraction: TimeInterval?
    /// Optional human-readable detail (e.g., "$18.40 / $50.00" or "Sonnet pool").
    public var detail: String?

    public init(
        id: String,
        title: String,
        usedPercent: Double,
        windowDurationSeconds: TimeInterval? = nil,
        resetsAt: Date? = nil,
        detail: String? = nil
    ) {
        self.id = id
        self.title = title
        self.usedPercent = min(max(usedPercent, 0), 100)
        self.windowDurationSeconds = windowDurationSeconds
        self.resetsAt = resetsAt
        self.detail = detail
    }

    public var remainingPercent: Double {
        max(0, min(100, 100 - usedPercent))
    }
}

/// Optional extra/overage credits or promotional banked resets.
public struct CreditsInfo: Codable, Hashable, Sendable {
    public var usedUSD: Double?
    public var limitUSD: Double?
    public var remainingUSD: Double?
    public var bankedResets: Int?
    public var note: String?
    public var unlimited: Bool?

    public init(
        usedUSD: Double? = nil,
        limitUSD: Double? = nil,
        remainingUSD: Double? = nil,
        bankedResets: Int? = nil,
        note: String? = nil
    ) {
        self.usedUSD = usedUSD
        self.limitUSD = limitUSD
        self.remainingUSD = remainingUSD
        self.bankedResets = bankedResets
        self.note = note
    }
}

public enum AccountHealthState: Codable, Hashable, Sendable {
    case ok
    case localOnly(reason: String)
    case authRequired(message: String)
    case error(message: String)

    public var isUsable: Bool {
        switch self {
        case .ok, .localOnly: return true
        case .authRequired, .error: return false
        }
    }

    public var statusMessage: String? {
        switch self {
        case .ok: return nil
        case .localOnly(let reason): return reason
        case .authRequired(let message): return message
        case .error(let message): return message
        }
    }
}

/// Point-in-time usage snapshot for one AccountProfile.
public struct UsageSnapshot: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { accountID }
    public var accountID: UUID
    public var provider: ProviderKind
    public var planName: String?
    public var accountEmail: String?
    /// A Cockpit entry may be selected by an opaque, case-sensitive ID even when it also has an email.
    var accountSelector: String?
    // Set when persisting a checked local connection. Older formats omit it.
    var sourceFingerprint: Data?
    public var windows: [QuotaWindow]
    public var credits: CreditsInfo?
    public var state: AccountHealthState
    public var fetchedAt: Date
    // Storage folds this back into the ISO date before returning a reading.
    var observationFraction: TimeInterval?
    /// A failed check or a local export may retain a reading from an earlier time.
    public var checkedAt: Date?
    /// Preserves pre-reset evidence when a cached Claude export is checked again.
    var firstCheckedAt: Date?
    /// Earliest next check after a provider rate limit, including across relaunches.
    public var retryAfter: Date?
    public var sourceLabel: String

    public init(
        accountID: UUID,
        provider: ProviderKind,
        planName: String? = nil,
        accountEmail: String? = nil,
        windows: [QuotaWindow] = [],
        credits: CreditsInfo? = nil,
        state: AccountHealthState = .ok,
        fetchedAt: Date = Date(),
        sourceLabel: String = "Live"
    ) {
        self.accountID = accountID
        self.provider = provider
        self.planName = planName
        self.accountEmail = accountEmail
        self.windows = windows
        self.credits = credits
        self.state = state
        self.fetchedAt = fetchedAt
        self.sourceLabel = sourceLabel
    }

    /// Primary window used for menu bar badges and sparklines (highest used % or first window).
    public var primaryWindow: QuotaWindow? {
        windows.max(by: { $0.usedPercent < $1.usedPercent })
    }

    public func isStale(threshold: TimeInterval = 35 * 60, now: Date = Date()) -> Bool {
        fetchedAt > now.addingTimeInterval(60) || now.timeIntervalSince(fetchedAt) > threshold
    }
}

/// Lightweight historical sample for 48-hour sparklines.
public struct UsageSample: Codable, Hashable, Sendable {
    public var timestamp: Date
    var observationFraction: TimeInterval?
    public var primaryUsedPercent: Double
    public var paceZone: PaceZone

    // Only a new observation made while its cache was unreadable needs
    // independent ownership evidence. Older history remains decodable.
    struct RecoveryOwner: Codable, Hashable, Sendable {
        let provider: ProviderKind
        let identifier: String
        // Cockpit may have several organizations under a single email.
        var selector: String? = nil
        // No path, CLI environment or credential reference is copied into history.
        var sourceFingerprint: Data? = nil

        func matches(_ other: RecoveryOwner?) -> Bool {
            guard let other, provider == other.provider, selector == other.selector,
                  sourceFingerprint == nil || sourceFingerprint == other.sourceFingerprint else { return false }
            if identifier.contains("@") {
                return identifier.caseInsensitiveCompare(other.identifier) == .orderedSame
            }
            return identifier == other.identifier
        }
    }
    var recoveryOwner: RecoveryOwner?
    // A series carries its connection on the newest point, including exports
    // with no email. Recovery observations can also carry their own owner.
    var seriesSource: Data?
    var seriesIdentity: Data?
    // The latest observation can outlive its snapshot. Two windows can
    // share a percentage, so the peak alone cannot identify a replay.
    var windowUsage: [String: Double]?
    var windowResets: [String: TimeInterval]?
    // Older caches rounded reset dates down to a whole second. Keep that
    // uncertainty until a matching export supplies the original precision.
    var windowResetsAreRounded: Bool?

    // Encode common fields directly. The string value is the existing
    // Codable representation of PaceZone, including in older files.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(primaryUsedPercent, forKey: .primaryUsedPercent)
        try container.encode(paceZone.rawValue, forKey: .paceZone)
        if let observationFraction { try container.encode(observationFraction, forKey: .observationFraction) }
        if let seriesSource { try container.encode(seriesSource, forKey: .seriesSource) }
        if let seriesIdentity { try container.encode(seriesIdentity, forKey: .seriesIdentity) }
        if let recoveryOwner { try container.encode(recoveryOwner, forKey: .recoveryOwner) }
        if let windowUsage { try container.encode(windowUsage, forKey: .windowUsage) }
        if let windowResets { try container.encode(windowResets, forKey: .windowResets) }
        if let windowResetsAreRounded {
            try container.encode(windowResetsAreRounded, forKey: .windowResetsAreRounded)
        }
    }

    public init(timestamp: Date, primaryUsedPercent: Double, paceZone: PaceZone) {
        self.timestamp = timestamp
        self.primaryUsedPercent = primaryUsedPercent
        self.paceZone = paceZone
    }
}

public extension UsageSample {
    var bucket: Double { floor(timestamp.timeIntervalSince1970 / 1200) }

    func positionInHistory(now: Date) -> Double {
        min(1, max(0, 1 - now.timeIntervalSince(timestamp) / (48 * 3600)))
    }
}

public extension Collection where Element == UsageSample {
    /// Leave a break after a missed sampling interval rather than interpolating an outage.
    var contiguousReadings: [[UsageSample]] {
        var segments: [[UsageSample]] = []
        for item in self {
            if let previous = segments.last?.last, (0...1).contains(item.bucket - previous.bucket) {
                segments[segments.count - 1].append(item)
            } else {
                segments.append([item])
            }
        }
        return segments
    }
}
