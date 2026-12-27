import Foundation

public extension UsageSnapshot {
    var localUsageMessage: String {
        switch provider {
        case .muse: return "Signed in, no active Muse Code subscription. Check your plan or choose another account."
        case .claude: return "Use Claude Code, then refresh to see a newer reading."
        default: return "Local activity only. Live quota unavailable."
        }
    }

    func hasCurrentUsage(now: Date = Date()) -> Bool {
        if currentWindow(now: now) != nil { return true }
        // Grok's monetary numbers describe its monthly window. They do not
        // establish a separate balance once that window has expired.
        guard provider != .grok, state == .ok, !isStale(now: now), let credits else { return false }
        // A mode label or an expired limit alone is not a current balance.
        return credits.unlimited == true ||
            [credits.usedUSD, credits.remainingUSD].compactMap { $0 }.contains { $0.isFinite && $0 >= 0 }
    }

    func visibleCredits(privateMode: Bool, now: Date) -> CreditsInfo? {
        guard var value = credits else { return nil }
        if provider == .grok, !windows.contains(where: { $0.id == "grok-monthly" && $0.isCurrent(now: now) }) {
            value.usedUSD = nil
            value.remainingUSD = nil
            value.limitUSD = nil
        }
        if privateMode { value.note = nil }
        guard value.unlimited == true || value.usedUSD != nil || value.remainingUSD != nil ||
                (value.bankedResets ?? 0) > 0 || value.note?.isEmpty == false else { return nil }
        return value
    }

    /// A reset ends a window's validity, even if the cache itself is still fresh.
    func currentWindow(now: Date = Date()) -> QuotaWindow? {
        guard state == .ok, !isStale(now: now) else { return nil }
        return windows.filter { $0.isCurrent(now: now) }.max { $0.usedPercent < $1.usedPercent }
    }
}

public extension QuotaWindow {
    func isCurrent(now: Date) -> Bool {
        usedPercent.isFinite && (0...100).contains(usedPercent) && (resetsAt.map { $0 > now } ?? true)
    }
}

/// One convention for numbers, bars, and their even-pace marks, including VoiceOver.
public struct QuotaPresentation {
    public let percent: Double
    public let label: String
    public let expected: Double?
    public let reset: String?
    public let status: String?
    public let zone: PaceZone
    public let isExpired: Bool

    public init(window: QuotaWindow, mode: DisplayPercentageMode, now: Date) {
        let assessment = PaceCalculator.assess(window: window, now: now)
        isExpired = !window.isCurrent(now: now)
        let raw = mode == .remaining ? window.remainingPercent : window.usedPercent
        percent = raw.isFinite ? min(max(raw, 0), 100) : 0
        label = "\(Self.number(percent)) \(mode == .remaining ? "left" : "used")"
        expected = isExpired ? nil : assessment.expectedUsedPercent.map { mode == .remaining ? 100 - $0 : $0 }
        reset = isExpired ? "Awaiting update" : PaceCalculator.formatResetCountdown(to: window.resetsAt, now: now)
        zone = isExpired ? .healthy : assessment.zone
        if isExpired { status = nil }
        else if window.usedPercent >= 100 { status = "Limit reached" }
        else if zone == .critical && window.usedPercent >= 88 { status = "Nearly empty" }
        else if zone == .critical { status = "Well above pace" }
        else if (assessment.deltaPercent ?? 0) > 3 { status = "Above pace" }
        else if zone != .healthy { status = "Running low" }
        else { status = nil }
    }

    public static func number(_ value: Double) -> String {
        guard value.isFinite, (0...100).contains(value) else { return "—" }
        if value > 0 && value < 1 { return "<1%" }
        if value > 99 && value < 100 { return ">99%" }
        return "\(Int(value.rounded()))%"
    }
}

public struct DashboardAccount: Identifiable {
    public var id: UUID { profile.id }
    public let profile: AccountProfile
    public let title: String
    public let identifier: String?
    public let snapshot: UsageSnapshot?

    public static func titles(_ profiles: [AccountProfile], privateMode: Bool) -> [UUID: String] {
        let active = profiles.filter(\.isEnabled)
        let byName = Dictionary(grouping: active, by: { $0.label.lowercased() })
        var counts = [ProviderKind: Int]()
        var names = [UUID: String]()
        for account in active {
            let provider = account.provider
            counts[provider, default: 0] += 1
            let numbered = "\(provider.displayName) \(counts[provider, default: 0])"
            if privateMode {
                names[account.id] = numbered
            } else if let matches = byName[account.label.lowercased()], matches.count > 1 {
                let sameProvider = matches.contains { $0.id != account.id && $0.provider == provider }
                names[account.id] = "\(sameProvider ? numbered : provider.displayName) · \(account.label)"
            } else {
                names[account.id] = account.label
            }
        }
        // A literal user label can also match a generated provider-prefixed title.
        // Resolve the final text, including any suffixes the user already supplied.
        var taken = Set<String>()
        for account in active {
            guard let base = names[account.id] else { continue }
            var title = base
            var suffix = 2
            while !taken.insert(title.lowercased()).inserted {
                title = "\(base) (\(suffix))"
                suffix += 1
            }
            names[account.id] = title
        }
        return names
    }

    public static func rows(profiles: [AccountProfile], snapshots: [UUID: UsageSnapshot],
                            privateMode: Bool, filter: ProviderKind?, search: String,
                            grouping: AccountGroupingMode, now: Date) -> [DashboardAccount] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let titles = titles(profiles, privateMode: privateMode)
        var rows = [DashboardAccount]()
        for profile in profiles where profile.isEnabled {
            let provider = profile.provider
            guard filter == nil || filter == provider else { continue }
            let snapshot = snapshots[profile.id]
            let title = titles[profile.id] ?? provider.displayName
            let identifier = privateMode ? nil : (snapshot?.accountEmail ?? profile.accountIdentifier)
            guard query.isEmpty || [title, provider.displayName, identifier ?? ""].contains(where: {
                $0.localizedStandardContains(query)
            }) else { continue }
            rows.append(Self(profile: profile, title: title, identifier: identifier, snapshot: snapshot))
        }
        switch grouping {
        case .byProvider:
            let groups = Dictionary(grouping: rows, by: { $0.profile.provider })
            return ProviderKind.allCases.flatMap { groups[$0] ?? [] }
        case .byUrgency:
            return rows.sorted {
                ($0.snapshot?.currentWindow(now: now)?.usedPercent ?? -1)
                    > ($1.snapshot?.currentWindow(now: now)?.usedPercent ?? -1)
            }
        case .customOrder: return rows
        }
    }
}
