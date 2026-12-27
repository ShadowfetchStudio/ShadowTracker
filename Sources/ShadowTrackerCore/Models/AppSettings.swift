import Foundation

public enum DisplayPercentageMode: String, CaseIterable, Codable, Sendable {
    case remaining
    case used

    public var title: String {
        switch self {
        case .remaining: return "Remaining %"
        case .used: return "Used %"
        }
    }
}

public enum MenuBarStyle: String, CaseIterable, Codable, Sendable {
    case iconAndLowest
    case iconAndPinned
    case iconOnly

    public var title: String {
        switch self {
        case .iconAndLowest: return "Gauge + Tightest Quota"
        case .iconAndPinned: return "Gauge + Pinned Account"
        case .iconOnly: return "Gauge Icon Only"
        }
    }
}

public enum AccountGroupingMode: String, CaseIterable, Codable, Sendable {
    case byProvider
    case byUrgency
    case customOrder

    public var title: String {
        switch self {
        case .byProvider: return "Group by Provider"
        case .byUrgency: return "Sort by Tightest Quota"
        case .customOrder: return "Custom Order"
        }
    }
}

public struct AppSettings: Codable, Equatable, Sendable {
    /// Background polling interval in seconds. Defaults to 60s ("update often").
    public var refreshIntervalSeconds: TimeInterval
    public var percentageMode: DisplayPercentageMode
    public var menuBarStyle: MenuBarStyle
    public var groupingMode: AccountGroupingMode
    public var showDemoDataWhenEmpty: Bool
    public var forceDemoMode: Bool
    public var showSparklines: Bool
    public var notifyOnRedZone: Bool
    // Optional backing keeps settings written by v1.3 decodable.
    private var hideDashboardDetails: Bool?
    public var privateDashboard: Bool {
        get { hideDashboardDetails ?? false }
        set { hideDashboardDetails = newValue }
    }

    public init(
        refreshIntervalSeconds: TimeInterval = 60,
        percentageMode: DisplayPercentageMode = .remaining,
        menuBarStyle: MenuBarStyle = .iconAndLowest,
        groupingMode: AccountGroupingMode = .byProvider,
        showDemoDataWhenEmpty: Bool = false,
        forceDemoMode: Bool = false,
        showSparklines: Bool = true,
        notifyOnRedZone: Bool = false
    ) {
        self.refreshIntervalSeconds = refreshIntervalSeconds
        self.percentageMode = percentageMode
        self.menuBarStyle = menuBarStyle
        self.groupingMode = groupingMode
        self.showDemoDataWhenEmpty = showDemoDataWhenEmpty
        self.forceDemoMode = forceDemoMode
        self.showSparklines = showSparklines
        self.notifyOnRedZone = notifyOnRedZone
    }

    public static let availableRefreshIntervals: [(label: String, seconds: TimeInterval)] = [
        ("Every 30 seconds", 30),
        ("Every 1 minute", 60),
        ("Every 2 minutes", 120),
        ("Every 5 minutes", 300),
        ("Every 15 minutes", 900),
    ]
}

public extension AppSettings {
    var pollingInterval: TimeInterval {
        Self.availableRefreshIntervals.contains { $0.seconds == refreshIntervalSeconds } ? refreshIntervalSeconds : 60
    }

    mutating func setPreview(_ enabled: Bool) {
        forceDemoMode = enabled
        showDemoDataWhenEmpty = false
    }
}
