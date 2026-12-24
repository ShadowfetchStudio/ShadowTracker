import Combine
import Foundation

/// Central @MainActor engine managing multi-account profiles, frequent concurrent polling,
/// stale-while-revalidate caching, 48-hour sparkline history, and optional demo data.
@MainActor
public final class UsageMonitorEngine: ObservableObject {
    @Published public private(set) var profiles: [AccountProfile]
    @Published public private(set) var snapshots: [UUID: UsageSnapshot]
    @Published public private(set) var history: [UUID: [UsageSample]]
    @Published public var settings: AppSettings {
        didSet {
            try? profileStore.saveSettings(settings)
            restartTimer()
            if settings.forceDemoMode != oldValue.forceDemoMode {
                Task { await refreshAll(force: true) }
            }
        }
    }
    @Published public private(set) var isRefreshing: Bool = false
    @Published public private(set) var lastRefreshAt: Date?

    private let profileStore: ProfileStore
    private let historyStore: UsageHistoryStore
    private let probes: [ProviderKind: any ProviderProbe]
    private var timerTask: Task<Void, Never>?

    public init(
        profileStore: ProfileStore = ProfileStore(),
        historyStore: UsageHistoryStore = UsageHistoryStore(),
        probes: [ProviderKind: any ProviderProbe]? = nil
    ) {
        self.profileStore = profileStore
        self.historyStore = historyStore
        self.probes = probes ?? [
            .codex: CodexProbe(),
            .claude: ClaudeProbe(),
            .antigravity: AntigravityProbe(),
            .grok: GrokProbe(),
            .muse: MuseProbe(),
        ]

        let savedSettings = profileStore.loadSettings()
        self.settings = savedSettings

        var loadedProfiles = profileStore.loadProfiles()
        if loadedProfiles.isEmpty {
            loadedProfiles = AccountDiscovery.discoverLocalAccounts()
            if !loadedProfiles.isEmpty {
                try? profileStore.saveProfiles(loadedProfiles)
            }
        }
        self.profiles = loadedProfiles
        self.snapshots = historyStore.loadCachedSnapshots()
        self.history = historyStore.loadHistory()
        self.lastRefreshAt = self.snapshots.values.map(\.fetchedAt).max()
    }

    deinit {
        timerTask?.cancel()
    }

    // MARK: - Lifecycle & Scheduling

    public func start() {
        restartTimer()
        Task { await refreshAll(force: true) }
    }

    public func stop() {
        timerTask?.cancel()
        timerTask = nil
    }

    public func refreshIfStale(maxAge: TimeInterval = 20) {
        if let last = lastRefreshAt, Date().timeIntervalSince(last) < maxAge {
            return
        }
        Task { await refreshAll(force: false) }
    }

    private func restartTimer() {
        timerTask?.cancel()
        let interval = max(15, settings.refreshIntervalSeconds)
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                guard !Task.isCancelled else { break }
                await self?.refreshAll(force: false)
            }
        }
    }

    // MARK: - Refreshing

    public func refreshAll(force: Bool = false) async {
        if isRefreshing && !force { return }
        isRefreshing = true
        defer {
            isRefreshing = false
            lastRefreshAt = Date()
        }

        if settings.forceDemoMode || (profiles.isEmpty && settings.showDemoDataWhenEmpty) {
            loadDemoData()
            return
        }

        let activeProfiles = profiles.filter(\.isEnabled)
        let probeMap = self.probes

        let results: [(UUID, UsageSnapshot)] = await withTaskGroup(of: (UUID, UsageSnapshot)?.self) { group in
            for profile in activeProfiles {
                guard let probe = probeMap[profile.provider] else { continue }
                group.addTask {
                    let snapshot = await probe.fetchUsage(for: profile)
                    return (profile.id, snapshot)
                }
            }
            var collected: [(UUID, UsageSnapshot)] = []
            for await item in group {
                if let item { collected.append(item) }
            }
            return collected
        }

        let now = Date()
        for (id, snapshot) in results {
            snapshots[id] = snapshot
            if let primary = snapshot.primaryWindow, snapshot.state.isUsable {
                let zone = PaceCalculator.worstZone(for: snapshot, now: now)
                historyStore.recordSample(
                    accountID: id,
                    usedPercent: primary.usedPercent,
                    paceZone: zone,
                    now: now,
                    into: &history
                )
            }
        }
        historyStore.saveCachedSnapshots(snapshots)
    }

    public func refreshAccount(_ profile: AccountProfile) async {
        guard let probe = probes[profile.provider] else { return }
        let snapshot = await probe.fetchUsage(for: profile)
        let now = Date()
        snapshots[profile.id] = snapshot
        if let primary = snapshot.primaryWindow, snapshot.state.isUsable {
            let zone = PaceCalculator.worstZone(for: snapshot, now: now)
            historyStore.recordSample(
                accountID: profile.id,
                usedPercent: primary.usedPercent,
                paceZone: zone,
                now: now,
                into: &history
            )
        }
        historyStore.saveCachedSnapshots(snapshots)
        lastRefreshAt = now
    }

    // MARK: - Account Management (Multi-Account)

    public func addProfile(_ profile: AccountProfile) {
        var newProfile = profile
        newProfile.sortOrder = profiles.count
        profiles.append(newProfile)
        persistProfiles()
        Task { await refreshAccount(newProfile) }
    }

    public func updateProfile(_ profile: AccountProfile) {
        guard let idx = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[idx] = profile
        persistProfiles()
        Task { await refreshAccount(profile) }
    }

    public func verifyAccount(_ profile: AccountProfile) async -> AccountVerificationResult {
        guard let probe = probes[profile.provider] else {
            let empty = UsageSnapshot(
                accountID: profile.id,
                provider: profile.provider,
                state: .error(message: "No probe registered for \(profile.provider.displayName).")
            )
            return AccountVerificationResult(
                isVerified: false,
                email: profile.accountIdentifier,
                planName: nil,
                summary: "Unsupported provider.",
                snapshot: empty
            )
        }

        let snapshot = await probe.fetchUsage(for: profile)
        let now = Date()
        snapshots[profile.id] = snapshot
        if let primary = snapshot.primaryWindow, snapshot.state.isUsable {
            let zone = PaceCalculator.worstZone(for: snapshot, now: now)
            historyStore.recordSample(
                accountID: profile.id,
                usedPercent: primary.usedPercent,
                paceZone: zone,
                now: now,
                into: &history
            )
        }
        historyStore.saveCachedSnapshots(snapshots)
        lastRefreshAt = now

        // Auto-fill detected email onto the saved profile if empty
        if let detectedEmail = snapshot.accountEmail, !detectedEmail.isEmpty,
           let idx = profiles.firstIndex(where: { $0.id == profile.id }),
           (profiles[idx].accountIdentifier ?? "").isEmpty {
            profiles[idx].accountIdentifier = detectedEmail
            persistProfiles()
        }

        let isVerified = snapshot.state.isUsable
        let summary: String
        if isVerified {
            let parts = [
                snapshot.accountEmail ?? profile.accountIdentifier,
                snapshot.planName,
                snapshot.windows.isEmpty ? nil : "\(snapshot.windows.count) quota window\(snapshot.windows.count == 1 ? "" : "s")",
            ].compactMap { $0 }.filter { !$0.isEmpty }
            summary = parts.isEmpty ? "Account verified." : "Verified · \(parts.joined(separator: " · "))"
        } else {
            summary = snapshot.state.statusMessage ?? "Sign-in required to verify this account."
        }

        return AccountVerificationResult(
            isVerified: isVerified,
            email: snapshot.accountEmail ?? profile.accountIdentifier,
            planName: snapshot.planName,
            summary: summary,
            snapshot: snapshot
        )
    }

    public func deleteProfile(id: UUID) {
        if let removed = profiles.first(where: { $0.id == id }) {
            switch removed.authSource {
            case .manualToken(let key), .webSession(let key):
                KeychainHelper.deleteToken(forAccountKey: key)
            default:
                break
            }
        }
        profiles.removeAll { $0.id == id }
        snapshots.removeValue(forKey: id)
        history.removeValue(forKey: id)
        persistProfiles()
        historyStore.saveCachedSnapshots(snapshots)
        historyStore.saveHistory(history)
    }

    public func togglePin(for id: UUID) {
        for idx in profiles.indices {
            if profiles[idx].id == id {
                profiles[idx].isPinnedToMenuBar.toggle()
            } else {
                profiles[idx].isPinnedToMenuBar = false
            }
        }
        persistProfiles()
    }

    public func moveProfiles(from source: IndexSet, to destination: Int) {
        // Simple manual array reorder without SwiftUI dependency in Core
        var moving: [AccountProfile] = []
        for idx in source.sorted(by: >) {
            moving.insert(profiles.remove(at: idx), at: 0)
        }
        let adjustedDest = min(destination - source.filter { $0 < destination }.count, profiles.count)
        profiles.insert(contentsOf: moving, at: max(0, adjustedDest))
        for idx in profiles.indices {
            profiles[idx].sortOrder = idx
        }
        persistProfiles()
    }

    @discardableResult
    public func scanLocalAccounts() -> Int {
        let beforeCount = profiles.count
        let discovered = AccountDiscovery.discoverLocalAccounts()
        profiles = AccountDiscovery.merge(discovered: discovered, into: profiles)
        persistProfiles()
        Task { await refreshAll(force: true) }
        return profiles.count - beforeCount
    }

    private func persistProfiles() {
        try? profileStore.saveProfiles(profiles)
    }

    // MARK: - Presentation Helpers

    public var displayedProfiles: [AccountProfile] {
        if settings.forceDemoMode || (profiles.isEmpty && settings.showDemoDataWhenEmpty) {
            return demoProfiles
        }
        return profiles.filter(\.isEnabled)
    }

    /// Headline metric for the macOS menu bar status item.
    public var menuBarSummary: (usedPercent: Double, zone: PaceZone, label: String?) {
        let active = displayedProfiles
        let activeSnapshots: [(AccountProfile, UsageSnapshot)] = active.compactMap { p in
            guard let snap = snapshots[p.id], snap.state.isUsable, snap.primaryWindow != nil else { return nil }
            return (p, snap)
        }

        guard !activeSnapshots.isEmpty else {
            return (0, .healthy, nil)
        }

        if settings.menuBarStyle == .iconAndPinned,
           let pinned = activeSnapshots.first(where: { $0.0.isPinnedToMenuBar }),
           let primary = pinned.1.primaryWindow {
            let zone = PaceCalculator.worstZone(for: pinned.1)
            return (primary.usedPercent, zone, formatMenuBarPercent(primary))
        }

        // Tightest quota (highest usedPercent across all enabled accounts)
        let worst = activeSnapshots.max {
            ($0.1.primaryWindow?.usedPercent ?? 0) < ($1.1.primaryWindow?.usedPercent ?? 0)
        }!
        let primary = worst.1.primaryWindow!
        let zone = PaceCalculator.worstZone(for: worst.1)
        return (primary.usedPercent, zone, formatMenuBarPercent(primary))
    }

    private func formatMenuBarPercent(_ window: QuotaWindow) -> String {
        switch settings.percentageMode {
        case .remaining:
            return "\(Int(round(window.remainingPercent)))%"
        case .used:
            return "\(Int(round(window.usedPercent)))%"
        }
    }

    // MARK: - Demo Mode (Multi-Account Preview)

    private var demoProfiles: [AccountProfile] = []

    private func loadDemoData() {
        let now = Date()
        let p1 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111101")!,
            provider: .codex,
            label: "Codex · Work",
            accountIdentifier: "alex@studio.dev",
            authSource: .customDirectory(path: "~/.codex-work"),
            isPinnedToMenuBar: true,
            sortOrder: 0
        )
        let p2 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111102")!,
            provider: .codex,
            label: "Codex · Personal",
            accountIdentifier: "alex.personal@icloud.com",
            authSource: .customDirectory(path: "~/.codex-personal"),
            sortOrder: 1
        )
        let p3 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111103")!,
            provider: .claude,
            label: "Claude · Max",
            accountIdentifier: "alex@studio.dev",
            authSource: .autoDetect,
            sortOrder: 2
        )
        let p4 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111104")!,
            provider: .antigravity,
            label: "Antigravity · Main",
            accountIdentifier: "alex@gmail.com",
            authSource: .multiAccountFile(path: "~/.antigravity_cockpit/credentials.json", accountKey: "alex@gmail.com"),
            sortOrder: 3
        )
        let p5 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111105")!,
            provider: .grok,
            label: "Grok · SuperGrok",
            accountIdentifier: "alex@x.ai",
            authSource: .autoDetect,
            sortOrder: 4
        )
        let p6 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111106")!,
            provider: .muse,
            label: "Muse · Power",
            accountIdentifier: "alex.muse",
            authSource: .autoDetect,
            sortOrder: 5
        )

        demoProfiles = [p1, p2, p3, p4, p5, p6]

        snapshots[p1.id] = UsageSnapshot(
            accountID: p1.id, provider: .codex, planName: "Pro", accountEmail: p1.accountIdentifier,
            windows: [
                QuotaWindow(id: "s1", title: "5-Hour Session", usedPercent: 64, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(2.3 * 3600)),
                QuotaWindow(id: "w1", title: "Weekly", usedPercent: 48, windowDurationSeconds: 604_800, resetsAt: now.addingTimeInterval(3.6 * 86_400)),
            ],
            credits: CreditsInfo(remainingUSD: 42.50, note: "Extra credits"),
            fetchedAt: now, sourceLabel: "Demo"
        )
        snapshots[p2.id] = UsageSnapshot(
            accountID: p2.id, provider: .codex, planName: "Plus", accountEmail: p2.accountIdentifier,
            windows: [
                QuotaWindow(id: "s2", title: "5-Hour Session", usedPercent: 22, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(3.8 * 3600)),
                QuotaWindow(id: "w2", title: "Weekly", usedPercent: 19, windowDurationSeconds: 604_800, resetsAt: now.addingTimeInterval(5.1 * 86_400)),
            ],
            fetchedAt: now, sourceLabel: "Demo"
        )
        snapshots[p3.id] = UsageSnapshot(
            accountID: p3.id, provider: .claude, planName: "Max 5x", accountEmail: p3.accountIdentifier,
            windows: [
                QuotaWindow(id: "s3", title: "5-Hour Session", usedPercent: 86, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(1.4 * 3600)),
                QuotaWindow(id: "w3", title: "7-Day Weekly", usedPercent: 62, windowDurationSeconds: 604_800, resetsAt: now.addingTimeInterval(2.8 * 86_400)),
            ],
            fetchedAt: now, sourceLabel: "Demo"
        )
        snapshots[p4.id] = UsageSnapshot(
            accountID: p4.id, provider: .antigravity, planName: "Antigravity", accountEmail: p4.accountIdentifier,
            windows: [
                QuotaWindow(id: "g4", title: "Gemini Pool", usedPercent: 34, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(3.1 * 3600)),
                QuotaWindow(id: "c4", title: "Claude + GPT Pool", usedPercent: 52, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(3.1 * 3600)),
            ],
            fetchedAt: now, sourceLabel: "Demo"
        )
        snapshots[p5.id] = UsageSnapshot(
            accountID: p5.id, provider: .grok, planName: "SuperGrok", accountEmail: p5.accountIdentifier,
            windows: [
                QuotaWindow(id: "w5", title: "Weekly Pool", usedPercent: 41, windowDurationSeconds: 604_800, resetsAt: now.addingTimeInterval(4.2 * 86_400)),
                QuotaWindow(id: "m5", title: "Monthly Cap", usedPercent: 36, windowDurationSeconds: 30 * 86_400, resetsAt: now.addingTimeInterval(14 * 86_400), detail: "$18.00 / $50.00"),
            ],
            credits: CreditsInfo(usedUSD: 18, limitUSD: 50, remainingUSD: 32, bankedResets: 2),
            fetchedAt: now, sourceLabel: "Demo"
        )
        snapshots[p6.id] = UsageSnapshot(
            accountID: p6.id, provider: .muse, planName: "Power", accountEmail: p6.accountIdentifier,
            windows: [
                QuotaWindow(id: "s6", title: "5-Hour Allowance", usedPercent: 28, windowDurationSeconds: 18_000, resetsAt: now.addingTimeInterval(3.9 * 3600)),
                QuotaWindow(id: "w6", title: "Weekly Pool", usedPercent: 44, windowDurationSeconds: 604_800, resetsAt: now.addingTimeInterval(3.2 * 86_400)),
            ],
            credits: CreditsInfo(note: "Contributor Mode: On"),
            fetchedAt: now, sourceLabel: "Demo"
        )

        // Synthetic smooth sparklines for demo accounts
        let curves: [UUID: [Double]] = [
            p1.id: [18, 22, 26, 31, 35, 42, 48, 53, 58, 61, 64],
            p2.id: [5, 8, 10, 12, 12, 14, 16, 18, 20, 21, 22],
            p3.id: [24, 32, 40, 49, 55, 63, 70, 74, 79, 83, 86],
            p4.id: [12, 16, 20, 24, 29, 33, 38, 42, 46, 49, 52],
            p5.id: [10, 14, 18, 22, 25, 29, 31, 35, 37, 39, 41],
            p6.id: [8, 12, 16, 20, 24, 27, 30, 34, 38, 41, 44],
        ]
        for (id, values) in curves {
            history[id] = values.enumerated().map { idx, val in
                let ts = now.addingTimeInterval(-Double(values.count - 1 - idx) * 3600 * 4)
                let zone: PaceZone = val >= 80 ? .critical : (val >= 60 ? .warning : .healthy)
                return UsageSample(timestamp: ts, primaryUsedPercent: val, paceZone: zone)
            }
        }
    }
}
