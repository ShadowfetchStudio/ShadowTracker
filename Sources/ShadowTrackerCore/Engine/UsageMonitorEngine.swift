import Combine
import Foundation

/// Main-actor coordinator. Each saved account has at most one outstanding probe.
/// The first run is inert until the user signs in or explicitly imports accounts.
@MainActor
public final class UsageMonitorEngine: ObservableObject {
    @Published public private(set) var profiles: [AccountProfile]
    @Published public private(set) var snapshots: [UUID: UsageSnapshot] = [:]
    @Published public private(set) var history: [UUID: [UsageSample]] = [:]
    @Published private var accountError: String?
    @Published private var readingError: String?
    @Published private var ownerError: String?
    @Published private var cleanupError: String?
    public var persistenceError: String? {
        let messages = [accountError, readingError, cleanupError, ownerError].compactMap { $0 }
        return messages.isEmpty ? nil : messages.joined(separator: " ")
    }
    @Published public private(set) var hasPendingCleanup = false
    @Published public private(set) var isRefreshing: Bool = false
    @Published public private(set) var lastRefreshAt: Date?
    @Published public var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            do {
                try profileStore.saveSettings(settings)
            } catch {
                accountError = "Settings couldn’t be saved. Changes will apply only until you quit."
            }
            let wasDemo = oldValue.forceDemoMode || (profiles.isEmpty && oldValue.showDemoDataWhenEmpty)
            if isDemoMode != wasDemo {
                changeDemoMode()
            }
            if oldValue.refreshIntervalSeconds != settings.refreshIntervalSeconds {
                restartTimer()
            }
        }
    }

    private let profileStore: ProfileStore
    private let historyStore: UsageHistoryStore
    private let probes: [ProviderKind: any ProviderProbe]
    private let deleteToken: (String) -> Bool
    private var timerTask: Task<Void, Never>?
    private var retentionTask: Task<Void, Never>?
    private var isRunning = false
    private var requests: [UUID: Task<UsageSnapshot?, Never>] = [:]
    private var cacheNeedsReload = false
    private var historyNeedsReload = false
    private var excludedHistory = Set<UUID>()
    private var matchedCacheIDs = Set<UUID>()
    private var checkedSources: [UUID: Data] = [:]
    private var withheldHistory: [UUID: [UsageSample]] = [:]
    private var legacySnapshots: [UUID: UsageSnapshot] = [:]
    // The two stores can recover on different polls. Only a verified disk
    // snapshot may supply missing evidence for a pre-upgrade trend.
    private var migrationSnapshots: [UUID: UsageSnapshot] = [:]
    private var draftGenerations: [UUID: UUID] = [:]
    @Published private var deferredDrafts: [UUID: UsageSnapshot] = [:]
    private let probeQueue = AccountProbeQueue()
    private var pendingCacheWrite = false
    private var pendingReadingIDs = Set<UUID>()
    private var readingRevision: UsageHistoryStore.Revision?
    private var cacheWriteFailed = false
    private var historyWriteFailed = false
    private var pendingOwners: [UUID: UsageSample.RecoveryOwner] = [:]
    private var savedOwners: [UUID: UsageSample.RecoveryOwner] = [:]
    // A restored row may reuse an ID with an entirely different connection.
    // Keep its previous data offscreen until a fresh check replaces both files.
    private var replacedSources = Set<UUID>()
    private var ownerStoreUnreadable = false
    private var pendingHistoryWrite = false
    private var canSaveProfiles = true
    private var persistedProfiles: [AccountProfile] = []
    private var liveData: (snapshots: [UUID: UsageSnapshot], history: [UUID: [UsageSample]], checked: Date?)?
    private var demoProfiles: [AccountProfile] = []

    public init(
        profileStore: ProfileStore = ProfileStore(),
        historyStore: UsageHistoryStore = UsageHistoryStore(),
        probes: [ProviderKind: any ProviderProbe]? = nil,
        deleteToken: @escaping (String) -> Bool = KeychainHelper.deleteToken(forAccountKey:)
    ) {
        self.profileStore = profileStore
        self.historyStore = historyStore
        self.deleteToken = deleteToken
        self.probes = probes ?? [
            .codex: CodexProbe(),
            .claude: ClaudeProbe(),
            .antigravity: AntigravityProbe(),
            .grok: GrokProbe(),
            .muse: MuseProbe(),
        ]
        var errors: [String] = []
        do {
            settings = try profileStore.readSettings()
        } catch {
            settings = AppSettings()
            errors.append("Couldn’t read settings.json. Using defaults.")
        }
        do {
            let snapshot = try profileStore.readProfileSnapshot()
            persistedProfiles = snapshot.stored
            var saved = snapshot.ordered
            // Preserve legacy aliases and their IDs. Pause only the redundant
            // entries so a single Muse home cannot trigger multiple commands.
            var activeMuse = Set<AuthSource>()
            var pausedDuplicate = false
            for index in saved.indices where saved[index].provider == .muse && saved[index].isEnabled {
                if !activeMuse.insert(AccountDiscovery.sourceIdentity(saved[index])).inserted {
                    saved[index].isEnabled = false
                    pausedDuplicate = true
                }
            }
            if pausedDuplicate {
                errors.append("A duplicate Muse connection is paused. Choose a different profile folder in Settings.")
            }
            profiles = Self.normalized(saved)
        } catch {
            profiles = []
            canSaveProfiles = false
            errors.append(Self.accountReadError)
        }

        do {
            savedOwners = try profileStore.readPendingOwners()
            pendingOwners = savedOwners
            for profile in profiles {
                guard let owner = savedOwners[profile.id] else { continue }
                if owner.sourceFingerprint == nil || !owner.matches(recoveryOwner(for: includingPendingOwner(profile))) {
                    replacedSources.insert(profile.id)
                }
            }
            if !savedOwners.isEmpty && profiles.isEmpty && canSaveProfiles {
                canSaveProfiles = false
                errors.append(Self.accountReadError)
            }
        } catch {
            ownerStoreUnreadable = true
            errors.append("Couldn’t read pending_owners.json. Restore it and reopen ShadowTracker.")
        }
        cacheNeedsReload = true
        historyNeedsReload = true
        recoverReadingStores()
        readingRevision = historyStore.revision
        let now = Date()
        lastRefreshAt = snapshots.values.map { $0.checkedAt ?? $0.fetchedAt }.filter { $0 <= now }.max()
        accountError = errors.isEmpty ? nil : errors.joined(separator: " ")
        retryCleanup()
        if isDemoMode { changeDemoMode() }
    }

    private func canBind(_ identifier: String, to profile: AccountProfile) -> Bool {
        guard !identifier.isEmpty else { return false }
        guard let previous = profile.accountIdentifier, !previous.isEmpty else { return true }
        // Discovery may only know a Cockpit key. The key remains in the
        // source, so a verified email can independently bind the user.
        guard profile.provider == .antigravity, !previous.contains("@"), identifier.contains("@"),
              case .multiAccountFile(_, let key) = profile.authSource else { return false }
        return previous == key
    }

    private func includingPendingOwner(_ profile: AccountProfile) -> AccountProfile {
        guard let owner = pendingOwners[profile.id], canBind(owner.identifier, to: profile),
              owner.provider == profile.provider, owner.sourceFingerprint != nil else { return profile }
        var resolved = profile
        resolved.accountIdentifier = owner.identifier
        return owner.matches(recoveryOwner(for: resolved)) ? resolved : profile
    }

    // A balance can verify identity without producing a chart point. Retry the
    // profile commit before merging a repaired cache, including on shutdown.
    private func commitPendingOwners() {
        guard canSaveProfiles, !ownerStoreUnreadable, !pendingOwners.isEmpty || !savedOwners.isEmpty else { return }
        let resolved = profiles.map(includingPendingOwner)
        do {
            if resolved != profiles {
                try profileStore.bindOwners(resolved, replacing: profiles, updating: &persistedProfiles)
                profiles = resolved
            }
            // Absence from a partially restored list is not an explicit deletion.
            for profile in resolved where !replacedSources.contains(profile.id) {
                pendingOwners[profile.id] = nil
            }
            ownerError = nil
        } catch {
            ownerError = "Couldn’t update accounts.json. Check storage and account changes, then refresh."
        }
        guard savedOwners != pendingOwners else { return }
        do {
            try profileStore.savePendingOwners(pendingOwners)
            savedOwners = pendingOwners
        } catch {
            ownerError = "Couldn’t save recovered account identities. Restore storage access and retry before quitting."
        }
    }

    // An unreadable map is not an empty map. Reconcile restored files with any
    // successful checks made while storage was unavailable before the next save.
    private func recoverReadingStores() {
        guard !ownerStoreUnreadable, cacheNeedsReload || historyNeedsReload else { return }
        let accounts = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, includingPendingOwner($0)) })
        var recoveredSnapshots = liveData?.snapshots ?? snapshots
        var recoveredHistory = liveData?.history ?? history
        if cacheNeedsReload, let saved = try? historyStore.readCachedSnapshots() {
            for (id, item) in saved {
                guard item.sourceLabel != "Demo" else { continue }
                if replacedSources.contains(id) || (accounts[id] == nil && pendingOwners[id] != nil) {
                    legacySnapshots[id] = item
                    continue
                }
                guard let profile = accounts[id] else { continue }
                if !profile.acceptsSavedReadings {
                    legacySnapshots[id] = item
                    continue
                }
                let expectedSource = sourceFingerprint(for: profile)
                if item.sourceFingerprint == nil, expectedSource != nil {
                    // An older cache cannot distinguish two folders with the
                    // same email or selector. Keep the row until a fresh check.
                    legacySnapshots[id] = item
                    continue
                }
                guard profile.provider == item.provider,
                      item.sourceFingerprint == expectedSource,
                      UsageRequest.checkingIdentity(item, for: profile) == item else {
                    excludedHistory.insert(id)
                    pendingHistoryWrite = true
                    continue
                }
                matchedCacheIDs.insert(id)
                if recoveredSnapshots[id] == nil { recoveredSnapshots[id] = item }
                if item.provider == .claude || item.windows.count > 1 {
                    migrationSnapshots[id] = item
                }
            }
            cacheNeedsReload = false
            // Reconcile any older series held back during the read failure.
            if !withheldHistory.isEmpty { historyNeedsReload = true }
        }
        if historyNeedsReload, let saved = try? historyStore.readHistory() {
            withheldHistory.removeAll()
            for (id, samples) in saved {
                if replacedSources.contains(id) || (accounts[id] == nil && pendingOwners[id] != nil) {
                    withheldHistory[id] = samples
                    continue
                }
                guard let profile = accounts[id] else { continue }
                guard profile.acceptsSavedReadings else {
                    withheldHistory[id] = samples
                    continue
                }
                // The newest ordinary point owns its prefix. A point made
                // during cache repair carries separate evidence and cannot
                // certify, or invalidate, earlier observations.
                let prefix = samples.last { $0.recoveryOwner == nil }
                let localSource = sourceFingerprint(for: profile)
                let provenSeries: Bool
                if localSource != nil {
                    provenSeries = ownsSeries(prefix, for: profile)
                } else {
                    provenSeries = prefix?.seriesSource == nil && matchedCacheIDs.contains(id)
                }
                let allowSeries = !excludedHistory.contains(id) && provenSeries
                var owner: UsageSample.RecoveryOwner?
                let verified = samples.filter { sample in
                    if let tag = sample.recoveryOwner {
                        if owner == nil { owner = recoveryOwner(for: profile) }
                        // A legacy selector in isolation cannot identify its file.
                        if tag.sourceFingerprint == nil && (localSource != nil || !matchedCacheIDs.contains(id)) { return false }
                        return tag.matches(owner)
                    }
                    return !cacheNeedsReload && allowSeries
                }
                if !cacheNeedsReload, !matchedCacheIDs.contains(id), !excludedHistory.contains(id),
                   verified.count < samples.count {
                    // A missing row does not establish a conflict or ownership.
                    // Preserve the unpaired series for a possible repair, but
                    // never pair it with the result of a failed poll.
                    withheldHistory[id] = samples
                    replacedSources.insert(id)
                } else if !cacheNeedsReload, verified.count < samples.count {
                    // Do not allow a later failed check to vouch for the old
                    // untagged series on restart. Clean history before cache.
                    excludedHistory.insert(id)
                    pendingHistoryWrite = true
                }
                if cacheNeedsReload {
                    let unknown = samples.filter { $0.recoveryOwner == nil }
                    if !unknown.isEmpty { withheldHistory[id] = unknown }
                }
                // A restored file can be newer than an export checked during
                // the outage. Discard only provisional replays. Keep recovery
                // points that were already on disk before this outage.
                var latest = verified.last
                if cacheNeedsReload, allowSeries, let prefix, prefix.timestamp > (latest?.timestamp ?? .distantPast) {
                    latest = prefix
                }
                if let latest, let pending = recoveredHistory[id] {
                    recoveredHistory[id] = pending.filter { $0.timestamp > latest.timestamp }
                }
                if !verified.isEmpty {
                    recoveredHistory[id] = Self.mergeHistory(verified, recoveredHistory[id] ?? [])
                }
            }
            historyNeedsReload = false
        }
        if !historyNeedsReload {
            for (id, saved) in migrationSnapshots {
                guard let last = recoveredHistory[id]?.indices.last, var point = recoveredHistory[id]?[last],
                      Self.upgrade(&point, from: saved) else { continue }
                recoveredHistory[id]?[last] = point
                pendingHistoryWrite = true
                // A provisional retry during the outage should not outlive
                // the restored pair. Never replace a later observation.
                if let provisional = recoveredSnapshots[id], provisional.fetchedAt == saved.fetchedAt,
                   case .localOnly = provisional.state, provisional.windows.isEmpty, saved.provider == .claude {
                    recoveredSnapshots[id] = saved
                    pendingCacheWrite = true
                }
            }
            migrationSnapshots.removeAll()
        }
        // Either file may return first. Reconcile the headline again when
        // the second arrives, even if the first was already written back.
        for (id, item) in recoveredSnapshots {
            guard let profile = accounts[id],
                  let conflict = inconsistentReading(item, for: profile, latest: recoveredHistory[id]?.last,
                                                     fromCache: true) else { continue }
            recoveredSnapshots[id] = conflict
            pendingCacheWrite = true
        }
        if liveData != nil {
            liveData?.snapshots = recoveredSnapshots
            liveData?.history = recoveredHistory
        } else {
            snapshots = recoveredSnapshots
            history = recoveredHistory
        }
        updateReadingError()
    }

    private func recoveryOwner(for profile: AccountProfile) -> UsageSample.RecoveryOwner? {
        var selector: String?
        if case .multiAccountFile(_, let key) = profile.authSource, !key.isEmpty { selector = key }
        let identifier = profile.accountIdentifier.flatMap { $0.isEmpty ? nil : $0 } ?? selector ?? ""
        // A local export without a username still needs its own recovery
        // marker so it cannot identify measurements preceding a cache failure.
        guard !identifier.isEmpty || sourceFingerprint(for: profile) != nil else { return nil }
        return .init(provider: profile.provider, identifier: identifier, selector: selector,
                     sourceFingerprint: sourceFingerprint(for: profile))
    }

    // The saved source is immutable between profile commits. Compute this
    // once per source, including when validating the cache and trend together.
    private var fingerprints: [AuthSource: Data] = [:]
    private var identities: [UUID: (identifier: String?, digest: Data)] = [:]

    private func identityFingerprint(for profile: AccountProfile) -> Data {
        if let entry = identities[profile.id], entry.identifier == profile.accountIdentifier {
            return entry.digest
        }
        let digest = profile.readingIdentity
        identities[profile.id] = (profile.accountIdentifier, digest)
        return digest
    }

    private func sourceFingerprint(for profile: AccountProfile) -> Data? {
        let source = profile.authSource
        if let cached = fingerprints[source] { return cached }
        guard let digest = source.readingFingerprint else { return nil }
        fingerprints[source] = digest
        return digest
    }

    private func updateReadingError() {
        var messages = [String]()
        if cacheNeedsReload { messages.append("Couldn’t read snapshot_cache.json. Restore it to resume saving readings.") }
        if historyNeedsReload { messages.append("Couldn’t read history_48h.json. Restore it to resume saving trends.") }
        if ownerStoreUnreadable { return }
        if messages.isEmpty && (historyWriteFailed || cacheWriteFailed) {
            messages.append("Some readings couldn’t be saved. Check available storage and refresh.")
        }
        let message = messages.isEmpty ? nil : messages.joined(separator: " ")
        if readingError != message { readingError = message }
    }

    private func historyForDisk(_ visible: [UUID: [UsageSample]]) -> [UUID: [UsageSample]] {
        guard !withheldHistory.isEmpty else { return visible }
        return withheldHistory.merging(visible, uniquingKeysWith: Self.mergeHistory)
    }

    // The two lists can interleave after successive repairs. A recovery
    // point replaces just its interval and cannot certify earlier samples.
    private static func mergeHistory(_ older: [UsageSample], _ newer: [UsageSample]) -> [UsageSample] {
        guard !newer.isEmpty else { return older }
        guard !older.isEmpty else { return newer }
        var intervals = [Double: UsageSample]()
        for sample in older { intervals[sample.bucket] = sample }
        for sample in newer { intervals[sample.bucket] = sample }
        var merged = intervals.values.sorted { $0.timestamp < $1.timestamp }
        if let marker = older.last(where: { $0.recoveryOwner == nil }),
           intervals[marker.bucket]?.recoveryOwner != nil,
           let last = merged.lastIndex(where: { $0.recoveryOwner == nil && $0.bucket < marker.bucket }) {
            merged[last].seriesSource = marker.seriesSource
            merged[last].seriesIdentity = marker.seriesIdentity
        }
        return Array(merged.suffix(144))
    }

    private func ownsSeries(_ sample: UsageSample?, for profile: AccountProfile) -> Bool {
        guard let source = sourceFingerprint(for: profile), sample?.seriesSource == source else { return false }
        return sample?.seriesIdentity == identityFingerprint(for: profile)
    }

    // A reset is part of the reading, even when usage is unchanged. The Claude
    // helper may report just one of its two limits at any given instant.
    private static func windowUsage(_ item: UsageSnapshot) -> [String: Double]? {
        guard item.windows.count > 1 || item.provider == .claude else { return nil }
        return Dictionary(item.windows.map { ($0.id, $0.usedPercent) }, uniquingKeysWith: max)
    }

    private static func windowResets(_ item: UsageSnapshot) -> [String: TimeInterval]? {
        guard item.windows.count > 1 || item.provider == .claude else { return nil }
        var resets = [String: TimeInterval]()
        for window in item.windows {
            resets[window.id] = window.resetsAt?.timeIntervalSinceReferenceDate
        }
        return resets
    }

    private static func matchesPeak(_ point: UsageSample, in item: UsageSnapshot, primary: QuotaWindow) -> Bool {
        let used = point.primaryUsedPercent
        if used == primary.usedPercent { return true }
        // Only natural expiry can lower a previously recorded peak.
        // A peak alone cannot certify a different limit already expired
        // when the legacy snapshot was checked.
        return used > primary.usedPercent && item.windows.contains { window in
            guard window.usedPercent == used, let reset = window.resetsAt, reset <= Date() else { return false }
            if item.provider == .claude, point.windowUsage == nil {
                return (item.firstCheckedAt ?? item.checkedAt ?? item.fetchedAt) < reset
            }
            return true
        }
    }

    private static func upgrade(_ point: inout UsageSample, from item: UsageSnapshot) -> Bool {
        guard point.windowResets == nil, point.timestamp == item.fetchedAt,
              let primary = item.currentWindow(), matchesPeak(point, in: item, primary: primary),
              let amounts = windowUsage(item), point.windowUsage == nil || point.windowUsage == amounts else {
            return false
        }
        point.windowUsage = amounts
        point.windowResets = windowResets(item)
        if item.provider == .claude { point.windowResetsAreRounded = true }
        return true
    }

    private static func matchesResets(_ point: UsageSample, in item: UsageSnapshot) -> Bool {
        guard let expected = point.windowResets, let actual = windowResets(item) else { return false }
        return expected == actual || (point.windowResetsAreRounded == true && actual.mapValues(floor) == expected)
    }

    private static func canRefine(_ point: UsageSample?, with item: UsageSnapshot) -> Bool {
        guard let point, point.windowResetsAreRounded == true,
              point.timestamp == item.fetchedAt, let primary = item.currentWindow() else { return false }
        return matchesPeak(point, in: item, primary: primary) && point.windowUsage == windowUsage(item)
            && matchesResets(point, in: item)
    }

    // Failed probes replace the snapshot but do not invalidate the last
    // confirmed observation. A different window can become primary when
    // a shorter limit resets before the first read or between checks.
    private func inconsistentReading(_ item: UsageSnapshot, for profile: AccountProfile,
                                     latest: UsageSample?, fromCache: Bool = false) -> UsageSnapshot? {
        // Older conflict snapshots kept the unconfirmed subscription tier.
        if item.provider == .muse, item.planName != nil, case .error = item.state,
           item.windows.isEmpty || (latest?.timestamp ?? .distantPast) > item.fetchedAt {
            var pending = item
            pending.planName = nil
            return pending
        }
        let inactive: Bool
        if case .localOnly = item.state, item.provider == .muse { inactive = true }
        else if item.state == .ok { inactive = false }
        else { return nil }
        var known = latest
        let id = profile.id
        if cacheNeedsReload, let held = withheldHistory[id]?.last,
           !replacedSources.contains(id), !excludedHistory.contains(id),
           held.timestamp > (known?.timestamp ?? .distantPast), ownsSeries(held, for: profile) {
            known = held
        }
        guard let known, known.timestamp >= item.fetchedAt else { return nil }
        // An inactive plan is authoritative only if it postdates the
        // active reading. An interrupted cache update can leave both.
        if !inactive {
            let now = Date()
            guard let window = item.currentWindow(now: now) else { return nil }
            if let values = known.windowUsage {
                // Do not advertise a fresh weekly balance in the uncertain
                // fraction of a second before an old cached session resets.
                let uncertain = fromCache && known.windowResetsAreRounded == true && item.windows.contains {
                    guard let reset = $0.resetsAt else { return false }
                    return (0..<1).contains(now.timeIntervalSince(reset))
                }
                if !uncertain, known.timestamp == item.fetchedAt, values == Self.windowUsage(item),
                   Self.matchesPeak(known, in: item, primary: window), Self.matchesResets(known, in: item) {
                    return nil
                }
            } else if item.provider != .claude, item.windows.count == 1,
                      known.timestamp.timeIntervalSince(item.fetchedAt) < 1,
                      window.usedPercent == known.primaryUsedPercent {
                // Single-limit legacy caches used whole-second ISO dates.
                return nil
            }
        }
        var waiting = item
        // A conflict says nothing about the user's subscription. Only the
        // provider may report an inactive plan.
        waiting.state = item.provider == .claude
            ? .localOnly(reason: "Use Claude Code, then refresh to see a newer reading.")
            : .error(message: "Usage readings disagree. Refresh to check again.")
        waiting.planName = nil
        waiting.windows = []
        waiting.credits = nil
        return waiting
    }

    private var snapshotsForDisk: [UUID: UsageSnapshot] {
        var stored = snapshots
        for (id, fingerprint) in checkedSources { stored[id]?.sourceFingerprint = fingerprint }
        for id in replacedSources where stored[id]?.hasCurrentUsage() != true { stored[id] = nil }
        return legacySnapshots.isEmpty ? stored : stored.merging(legacySnapshots) { _, preserved in preserved }
    }

    private static let accountReadError = "Couldn’t read accounts.json. Your file is untouched. Restore it and reopen ShadowTracker before editing accounts."

    deinit {
        retentionTask?.cancel()
        timerTask?.cancel()
        for task in requests.values { task.cancel() }
    }

    public func dismissPersistenceError() {
        accountError = nil
        readingError = nil
        cleanupError = nil
    }

    // MARK: - Lifecycle and scheduling

    public func start() {
        isRunning = true
        scheduleExpiry()
        restartTimer()
        refreshEnabledProfiles()
    }

    public func stop() {
        isRunning = false
        retentionTask?.cancel()
        timerTask?.cancel()
        timerTask = nil
        cancelRequests()
    }

    public func refreshIfStale(maxAge: TimeInterval = 20) {
        let now = Date()
        let due = profiles.filter { profile in
            guard profile.isEnabled else { return false }
            // A failed request can leave an old reading. Avoid retrying on every click.
            if let reading = snapshots[profile.id] {
                let checked = reading.checkedAt ?? reading.fetchedAt
                if checked <= now,
                   now.timeIntervalSince(checked) < maxAge { return false }
            }
            return true
        }
        beginBatch(due)
    }

    // A paused profile still ages out. Sleep until the oldest sample expires,
    // independently of network polling, without writing on idle ticks.
    private func scheduleExpiry() {
        retentionTask?.cancel()
        guard isRunning, let oldest = historyForDisk(liveData?.history ?? history).values.compactMap({ $0.first?.timestamp }).min() else { return }
        let delay = min(172_800, max(1, oldest.timeIntervalSinceNow + 172_801))
        retentionTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            self?.expireHistory()
        }
    }

    func expireHistory(now: Date = Date()) {
        withReadingCommit { pruneHistory(now: now) }
    }

    private func pruneHistory(now: Date) {
        let current = liveData?.history ?? history
        let pruned = current.compactMapValues { samples -> [UsageSample]? in
            let recent = samples.filter { now.timeIntervalSince($0.timestamp) <= 172_800 }
            return recent.isEmpty ? nil : recent
        }
        let held = withheldHistory
        withheldHistory = held.compactMapValues { series in
            let recent = series.filter { now.timeIntervalSince($0.timestamp) <= 172_800 }
            return recent.isEmpty ? nil : recent
        }
        if current != pruned || held != withheldHistory {
            if liveData != nil { liveData?.history = pruned } else { history = pruned }
            if historyNeedsReload || !historyStore.saveHistory(historyForDisk(pruned)) {
                pendingHistoryWrite = true
                historyWriteFailed = !historyNeedsReload
                updateReadingError()
            }
        }
        scheduleExpiry()
    }

    private func restartTimer() {
        timerTask?.cancel()
        timerTask = nil
        guard isRunning, !isDemoMode, profiles.contains(where: \.isEnabled) else { return }
        let interval = settings.pollingInterval
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                guard !Task.isCancelled else { break }
                await self?.refreshAll()
            }
        }
    }

    // MARK: - Refreshing

    private func refreshEnabledProfiles() {
        beginBatch(profiles)
    }

    private func beginBatch(_ batch: [AccountProfile]) {
        let work = batch.compactMap { enqueue($0) }
        guard !work.isEmpty else { return }
        Task { [weak self] in
            for task in work { _ = await task.value }
            if let self, !self.requests.isEmpty { self.flushReadings() }
        }
    }

    public func refreshAll(force: Bool = false) async {
        guard !Task.isCancelled else { return }
        // Wake, open, manual and scheduled refreshes all share in-flight work.
        // Start every probe before waiting, so fast accounts can publish immediately.
        let work = profiles.compactMap { enqueue($0) }
        for task in work { _ = await task.value }
        // A newer batch may still be active when every request from this one ends.
        if !work.isEmpty && !requests.isEmpty { flushReadings() }
    }

    public func refreshAccount(_ profile: AccountProfile) async {
        guard !Task.isCancelled, profile.isEnabled,
              let current = profiles.first(where: { $0.id == profile.id }),
              current.provider == profile.provider, current.authSource == profile.authSource else { return }
        _ = await enqueue(current)?.value
    }

    @discardableResult
    private func enqueue(_ current: AccountProfile) -> Task<UsageSnapshot?, Never>? {
        guard !isDemoMode, current.isEnabled, let probe = probes[current.provider] else { return nil }
        if let existing = requests[current.id] { return existing }
        guard deferredReading(for: current) == nil else { return nil }
        let queue = probeQueue
        let task = Task<UsageSnapshot?, Never> { [weak self] in
            await queue.acquire(current.id)
            defer { queue.release(current.id) }
            guard !Task.isCancelled else { return nil }
            let raw: UsageSnapshot?
            if !current.acceptsSavedReadings {
                let advice = current.hasBoundCredential
                    ? "Edit Connection and choose a Muse profile folder. Muse CLI can’t select an entry in this file."
                    : "Reconnect this older account to verify its provider."
                raw = UsageSnapshot(accountID: current.id, provider: current.provider,
                                    state: .authRequired(message: advice))
            } else if self?.deferredReading(for: current) != nil {
                // A queued poll can inherit a wait from a failed draft. It has
                // made no observation and must leave the saved quota intact.
                raw = nil
            } else {
                raw = await probe.fetchUsage(for: current)
            }
            // Removing or replacing a profile cancels its task. Some providers
            // still return after cancellation, even after reuse of the same ID.
            guard !Task.isCancelled, let self else { return nil }
            self.requests.removeValue(forKey: current.id)
            defer {
                if self.requests.isEmpty {
                    self.isRefreshing = false
                    self.flushReadings()
                }
            }
            guard let raw else { return nil }
            var result = self.checkedReading(raw, for: current)
            // A status line can export twice in one second. A conflicting
            // value at the same capture time cannot advance the trend.
            if self.startsSeparateSeries(result, for: current) {
                if self.history[current.id] != nil {
                    self.history[current.id] = nil
                    self.pendingHistoryWrite = true
                }
            } else if result.provider == .claude, let last = self.history[current.id]?.indices.last,
                      (self.snapshots[current.id]?.fetchedAt ?? .distantPast) <= result.fetchedAt
                        || self.snapshots[current.id]?.hasCurrentUsage() != true,
                      Self.canRefine(self.history[current.id]?[last], with: result) {
                // Only the original provider export can settle the precision
                // of a rounded snapshot. A cached fallback cannot do so.
                self.history[current.id]?[last].windowResets = Self.windowResets(result)
                self.history[current.id]?[last].windowResetsAreRounded = nil
                self.pendingHistoryWrite = true
            } else if result.state == .ok, let saved = self.snapshots[current.id],
               saved.fetchedAt >= result.fetchedAt, saved.hasCurrentUsage() {
                result = saved
            }
            result = self.inconsistentReading(result, for: current, latest: self.history[current.id]?.last) ?? result
            self.record(result, for: current, checkedAt: Date())
            return result
        }
        requests[current.id] = task
        if !isRefreshing { isRefreshing = true }
        return task
    }

    private func cancelRequests() {
        for task in requests.values { task.cancel() }
        requests.removeAll()
        draftGenerations.removeAll()
        isRefreshing = false
        flushReadings()
    }

    private func invalidateRequest(for id: UUID) {
        draftGenerations[id] = nil
        requests.removeValue(forKey: id)?.cancel()
        isRefreshing = !requests.isEmpty
    }

    // A legacy selector (or unnamed local folder) identifies a source,
    // not the person using it. Bind the first email without transferring
    // measurements unless a checked cache establishes continuity.
    private func startsSeparateSeries(_ item: UsageSnapshot, for profile: AccountProfile) -> Bool {
        guard let email = item.accountEmail, canBind(email, to: profile), email.contains("@"),
              sourceFingerprint(for: profile) != nil, item.hasCurrentUsage() else { return false }
        return snapshots[profile.id]?.accountEmail?.caseInsensitiveCompare(email) != .orderedSame
    }

    private func checkedReading(_ raw: UsageSnapshot, for profile: AccountProfile) -> UsageSnapshot {
        guard raw.accountID == profile.id, raw.provider == profile.provider else {
            return UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                 state: .error(message: "Couldn’t match this reading to the account. Try refreshing."))
        }
        // Local CLI folders don't necessarily have a known email at import.
        // Keep their first reported identity across retries, sign-out, and relaunch.
        var expected = includingPendingOwner(profile)
        if expected.accountIdentifier?.contains("@") != true,
           let email = snapshots[profile.id]?.accountEmail, email.contains("@"),
           expected.provider != .antigravity || canBind(email, to: expected) {
            expected.accountIdentifier = email
        }
        var checked = UsageRequest.checkingIdentity(raw, for: expected)
        if expected.hasBoundCredential, let email = expected.accountIdentifier, email.contains("@") {
            checked.accountEmail = email
        }
        return checked
    }

    private func record(_ result: UsageSnapshot, for current: AccountProfile, checkedAt: Date? = nil) {
        let id = result.accountID
        var snapshot = result
        if case .error(let message) = result.state,
           let old = snapshots[id], old.provider == result.provider, !old.windows.isEmpty,
           old.state == .ok || old.sourceLabel == "Last known" {
            // Retain the time of the reading, not the time of the failed check.
            snapshot = old
            snapshot.sourceLabel = "Last known"
            snapshot.state = .error(message: message)
        }
        snapshot.retryAfter = result.retryAfter
        if let checkedAt {
            if snapshot.provider == .claude, snapshot.firstCheckedAt == nil {
                snapshot.firstCheckedAt = snapshot.checkedAt ?? checkedAt
            }
            snapshot.checkedAt = checkedAt
        }
        checkedSources[id] = sourceFingerprint(for: current)
        let usable = snapshot.hasCurrentUsage()
        if usable, !replacedSources.contains(id) { legacySnapshots[id] = nil }
        if checkedSources[id] != nil {
            let cachedEmail = snapshots[id]?.accountEmail
            let observed = usable ? snapshot.accountEmail ?? snapshot.accountSelector : nil
            // A failed or mismatched first check must not lose a validated
            // email from an older cache that only stored the key in accounts.
            if let identity = observed ?? cachedEmail, canBind(identity, to: current),
               observed != nil || (matchedCacheIDs.contains(id) && identity.contains("@")) {
                var resolved = current
                resolved.accountIdentifier = identity
                pendingOwners[id] = recoveryOwner(for: resolved)
                if identity.contains("@"), cachedEmail?.caseInsensitiveCompare(identity) == .orderedSame,
                   let index = history[id]?.lastIndex(where: { $0.recoveryOwner == nil }) {
                    history[id]?[index].seriesIdentity = identityFingerprint(for: resolved)
                    pendingHistoryWrite = true
                }
            }
        }
        if deferredDrafts[id] != nil { deferredDrafts[id] = nil }
        snapshots[id] = snapshot
        lastRefreshAt = snapshot.checkedAt ?? Date()
        pendingReadingIDs.insert(id)
        pendingCacheWrite = true
        if let primary = snapshot.currentWindow(),
           (history[id]?.last?.timestamp ?? .distantPast) < snapshot.fetchedAt {

            let resolved = includingPendingOwner(current)
            let recovery = cacheNeedsReload ? recoveryOwner(for: resolved) : nil
            historyStore.recordSample(
                accountID: id,
                usedPercent: primary.usedPercent,
                paceZone: PaceCalculator.assess(window: primary).zone,
                now: snapshot.fetchedAt,
                into: &history,
                persist: false,
                seriesSource: recovery == nil ? checkedSources[id] : nil,
                seriesIdentity: recovery == nil && checkedSources[id] != nil ? identityFingerprint(for: resolved) : nil,
                windowUsage: Self.windowUsage(snapshot),
                windowResets: Self.windowResets(snapshot)
            )
            if let recovery, let index = history[id]?.indices.last {
                history[id]?[index].recoveryOwner = recovery
            }
            pendingHistoryWrite = true
        }
    }

    // Acquire in the same order as reconnect and cleanup. Decode the maps
    // again only when another writer has committed new data since our load.
    private func withReadingCommit(_ operation: () -> Void) {
        guard canSaveProfiles, !ownerStoreUnreadable else { return }
        do {
            try profileStore.withMatchingConnections(persistedProfiles) {
                try historyStore.withReadingTransaction {
                    let current = historyStore.revision
                    if let prior = readingRevision,
                       (!cacheNeedsReload && prior.cache != current.cache)
                        || (!historyNeedsReload && prior.history != current.history) {
                        guard liveData == nil else { throw ProfileStore.Conflict() }
                        reloadReadingMaps(from: try historyStore.currentMaps())
                    }
                    operation()
                    readingRevision = historyStore.revision
                }
            }
        } catch is ProfileStore.Conflict {
            accountError = Self.profileConflict
        } catch {
            readingError = "Couldn’t verify the saved accounts and readings. Check storage and reopen ShadowTracker."
        }
    }

    private func flushReadings() {
        commitPendingOwners()
        guard pendingCacheWrite || pendingHistoryWrite || cacheNeedsReload || historyNeedsReload
                || !replacedSources.isEmpty else { return }
        withReadingCommit { savePendingReadings() }
    }

    /// Save the full account dictionaries once per batch, not once per response.
    private func savePendingReadings() {
        recoverReadingStores()
        guard liveData == nil else { return }
        var replacements = Set<UUID>()
        if !replacedSources.isEmpty, !cacheNeedsReload, !historyNeedsReload {
            for id in replacedSources where snapshots[id]?.hasCurrentUsage() == true {
                legacySnapshots[id] = nil
                withheldHistory[id] = nil
                pendingHistoryWrite = true
                pendingCacheWrite = true
                replacements.insert(id)
            }
        }
        if pendingHistoryWrite {
            historyWriteFailed = !historyNeedsReload && !historyStore.saveHistory(historyForDisk(history))
            pendingHistoryWrite = historyNeedsReload || historyWriteFailed
            scheduleExpiry()
        }
        // Keep evidence of a mismatched identity until its old trend has been
        // durably removed. Otherwise a failed poll + relaunch could reattach it.
        if !pendingHistoryWrite { excludedHistory.removeAll() }
        if pendingCacheWrite && excludedHistory.isEmpty {
            cacheWriteFailed = !cacheNeedsReload && !historyStore.saveCachedSnapshots(snapshotsForDisk)
            pendingCacheWrite = cacheNeedsReload || cacheWriteFailed
        }
        // A crash or failed save must retain the on-disk guard. Clear it last.
        if !replacements.isEmpty, !pendingHistoryWrite, !pendingCacheWrite {
            // A replacement may be the first check to establish this owner.
            // The journal is cleared only once that profile write also succeeds.
            replacedSources.subtract(replacements)
            commitPendingOwners()
        }
        if !pendingHistoryWrite && !pendingCacheWrite { pendingReadingIDs.removeAll(keepingCapacity: true) }
        updateReadingError()
    }

    // MARK: - Verification

    private func deferredReading(for profile: AccountProfile) -> UsageSnapshot? {
        let now = Date()
        if let saved = snapshots[profile.id], saved.provider == profile.provider,
           let retry = saved.retryAfter, retry > now { return saved }
        guard let draft = deferredDrafts[profile.id] else { return nil }
        guard let deadline = draft.retryAfter, deadline > now else { return nil }
        return draft.provider == profile.provider ? draft : nil
    }

    /// A draft must never replace a saved account's readings or history, even
    /// during an edit with the same ID. Carry task-local credentials to the probe.
    public func verifyDraft(_ profile: AccountProfile) async -> AccountVerificationResult {
        guard !isDemoMode, !Task.isCancelled, let probe = probes[profile.provider] else {
            return unavailable(profile)
        }
        let original = profiles.first { $0.id == profile.id }
        // An account can be paused and resumed, or removed and re-added,
        // before the previous probe exits. Equality alone misses that change.
        let generation = original.map { _ in draftGenerations[profile.id] ?? UUID() }
        draftGenerations[profile.id] = generation
        await probeQueue.acquire(profile.id)
        defer { probeQueue.release(profile.id) }
        let current = profiles.first { $0.id == profile.id }
        guard !isDemoMode, !Task.isCancelled, draftGenerations[profile.id] == generation,
              current?.matchesEditor(original) ?? (original == nil)
        else { return unavailable(profile) }
        if let deadline = deferredReading(for: profile)?.retryAfter {
            return verification(for: profile, snapshot: UsageRequest.waiting(profile: profile, until: deadline))
        }
        let snapshot = await probe.fetchUsage(for: profile)
        guard !isDemoMode, !Task.isCancelled, draftGenerations[profile.id] == generation,
              snapshot.accountID == profile.id,
              snapshot.provider == profile.provider else { return unavailable(profile) }
        if let deadline = snapshot.retryAfter, deadline > Date() {
            // Keep expired no-reading cards actionable until a real poll replaces
            // them. Limit unrelated, unsaved drafts to their active wait.
            deferredDrafts = deferredDrafts.filter { id, wait in
                (wait.retryAfter ?? .distantPast) > Date() ||
                    (snapshots[id] == nil && profiles.contains { $0.id == id })
            }
            // Keep only the provider wait instruction, never the draft identity or usage.
            deferredDrafts[profile.id] = UsageRequest.waiting(profile: profile, until: deadline)
        }
        return verification(for: profile, snapshot: snapshot)
    }

    public func verifyAccount(_ profile: AccountProfile) async -> AccountVerificationResult {
        guard profiles.contains(profile) else { return await verifyDraft(profile) }
        if let deadline = deferredReading(for: profile)?.retryAfter {
            return verification(for: profile, snapshot: UsageRequest.waiting(profile: profile, until: deadline))
        }
        guard !Task.isCancelled, let snapshot = await enqueue(profile)?.value,
              !Task.isCancelled, let idx = profiles.firstIndex(where: { $0.id == profile.id }),
              profiles[idx].authSource == profile.authSource, profiles[idx].provider == profile.provider,
              profiles[idx].isEnabled else { return unavailable(profile) }
        let result = verification(for: profile, snapshot: snapshot)
        if result.isVerified, let email = snapshot.accountEmail, !email.isEmpty,
           (profiles[idx].accountIdentifier ?? "").isEmpty {
            var updated = profiles
            updated[idx].accountIdentifier = email
            persist(updated)
        }
        return result
    }

    private func unavailable(_ profile: AccountProfile) -> AccountVerificationResult {
        let message = isDemoMode ? "Exit the preview to verify accounts." : "Verification unavailable. Check the account and try again."
        return verification(for: profile, snapshot: UsageSnapshot(
            accountID: profile.id, provider: profile.provider, state: .error(message: message)
        ))
    }

    private func verification(for profile: AccountProfile, snapshot: UsageSnapshot) -> AccountVerificationResult {
        let verified = snapshot.hasCurrentUsage()
        let summary: String
        if verified {
            let now = Date()
            let count = snapshot.windows.filter { $0.isCurrent(now: now) }.count
            let parts = [
                snapshot.accountEmail ?? profile.accountIdentifier,
                snapshot.planName,
                count == 0 ? nil : "\(count) quota window\(count == 1 ? "" : "s")",
            ].compactMap { $0 }.filter { !$0.isEmpty }
            summary = parts.isEmpty ? "Account verified." : "Verified · \(parts.joined(separator: " · "))"
        } else {
            summary = snapshot.state.statusMessage ?? "Couldn’t verify current usage. Try again."
        }
        return AccountVerificationResult(
            isVerified: verified,
            email: snapshot.accountEmail ?? profile.accountIdentifier,
            planName: snapshot.planName,
            summary: summary,
            snapshot: snapshot
        )
    }

    // MARK: - Account management

    @discardableResult
    public func addProfile(_ profile: AccountProfile, verifiedSnapshot: UsageSnapshot? = nil) -> Bool {
        guard !profiles.contains(where: { $0.id == profile.id }),
              !hasDuplicateMuseSource(profile),
              persist(profiles + [profile], preferring: profile) else { return false }
        connect(profile, snapshot: verifiedSnapshot)
        return true
    }

    private func hasDuplicateMuseSource(_ profile: AccountProfile) -> Bool {
        profile.provider == .muse && profile.isEnabled && profiles.contains {
            $0.id != profile.id && $0.provider == .muse && $0.isEnabled &&
                AccountDiscovery.sourceIdentity($0) == AccountDiscovery.sourceIdentity(profile)
        }
    }

    @discardableResult
    public func updateProfile(_ profile: AccountProfile, verifiedSnapshot: UsageSnapshot? = nil) -> Bool {
        guard !isDemoMode, let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return false }
        var updated = profiles
        let previous = updated[index]
        updated[index] = profile
        guard previous.provider == profile.provider else { return false }
        if hasDuplicateMuseSource(profile) {
            accountError = "That Muse profile is already active. Choose another folder or pause the other connection."
            return false
        }
        let changed = previous.authSource != profile.authSource
            || previous.accountIdentifier != profile.accountIdentifier
        if changed {
            guard canSaveProfiles, !ownerStoreUnreadable else { return false }
            do {
                let replacement = try profileStore.withCurrentProfiles(persistedProfiles) {
                    try historyStore.replaceReadings(for: profile.id, retaining: { old, series in
                        guard !previous.hasBoundCredential, profile.hasBoundCredential,
                              let old, old.provider == profile.provider, old.state == .ok,
                              !old.windows.isEmpty || old.credits != nil,
                              let email = previous.accountIdentifier, email.contains("@"),
                              old.accountEmail?.caseInsensitiveCompare(email) == .orderedSame,
                              let verifiedSnapshot, verifiedSnapshot.accountID == profile.id,
                              verifiedSnapshot.provider == profile.provider, verifiedSnapshot.hasCurrentUsage(),
                              verifiedSnapshot.accountEmail?.caseInsensitiveCompare(email) == .orderedSame else { return nil }
                        let owner = recoveryOwner(for: profile)
                        return series?.filter { $0.recoveryOwner?.matches(owner) ?? true }
                    }, commit: {
                        persist(updated, preferring: profile, retiring: previous)
                    })
                }
                guard let replacement else { return false }
                invalidateRequest(for: profile.id)
                deferredDrafts[profile.id] = nil
                pendingOwners[profile.id] = nil
                replacedSources.remove(profile.id)
                reloadReadingMaps(replacing: profile.id, from: replacement)
                readingRevision = historyStore.revision
                retryCleanup()
            } catch is ProfileStore.Conflict {
                accountError = Self.profileConflict
                return false
            } catch is UsageHistoryStore.RollbackFailure {
                accountError = "The account didn’t change, but some readings couldn’t be restored. Check storage before reopening."
                return false
            } catch {
                accountError = "Couldn’t update the connection. Check the account and usage files and storage permissions."
                return false
            }
        } else {
            guard persist(updated, preferring: profile) else { return false }
            if !profile.isEnabled || verifiedSnapshot != nil { invalidateRequest(for: profile.id) }
        }
        if changed || !previous.isEnabled || verifiedSnapshot != nil { connect(profile, snapshot: verifiedSnapshot) }
        if !isRefreshing { flushReadings() }
        return true
    }

    // Reapply the ordinary ownership checks to the latest durable sibling data.
    // Keep only newer local observations from an unfinished batch ahead of it.
    private func reloadReadingMaps(replacing id: UUID? = nil, from disk: UsageHistoryStore.ReadingMaps) {
        snapshots = snapshots.filter { key, local in
            guard key != id, pendingCacheWrite, pendingReadingIDs.contains(key) else { return false }
            guard let saved = disk.cache[key] else { return true }
            if local.fetchedAt != saved.fetchedAt { return local.fetchedAt > saved.fetchedAt }
            // A later check of the same capture cannot establish a different
            // quota. Keep the committed value on ties, but retain failed checks.
            if local.state == .ok && saved.state == .ok { return false }
            return (local.checkedAt ?? local.fetchedAt) > (saved.checkedAt ?? saved.fetchedAt)
        }
        var pending = [UUID: [UsageSample]]()
        if pendingHistoryWrite {
            for (key, series) in history where key != id && pendingReadingIDs.contains(key) {
                let latest = disk.history[key]?.last?.timestamp ?? .distantPast
                let newer = series.filter { $0.timestamp > latest }
                if !newer.isEmpty { pending[key] = newer }
            }
        }
        history = pending
        legacySnapshots.removeAll()
        migrationSnapshots.removeAll()
        withheldHistory.removeAll()
        if let id { excludedHistory.remove(id) }
        cacheNeedsReload = true
        historyNeedsReload = true
        matchedCacheIDs.removeAll()
        checkedSources = checkedSources.filter { snapshots[$0.key] != nil }
        // Only a verified legacy reconnect can retain this row without a cache.
        if let id, disk.history[id] != nil { matchedCacheIDs.insert(id) }
        recoverReadingStores()
    }

    private func connect(_ profile: AccountProfile, snapshot: UsageSnapshot?) {
        guard profile.isEnabled else { return }
        if let snapshot, snapshot.accountID == profile.id, snapshot.provider == profile.provider, snapshot.state == .ok {
            record(snapshot, for: profile)
            flushReadings()
        } else {
            enqueue(profile)
        }
    }

    @discardableResult
    public func deleteProfile(id: UUID) -> Bool {
        guard let removed = profiles.first(where: { $0.id == id }),
              persist(profiles.filter { $0.id != id }, retiring: removed) else { return false }
        invalidateRequest(for: id)
        snapshots.removeValue(forKey: id)
        history.removeValue(forKey: id)
        legacySnapshots[id] = nil
        migrationSnapshots[id] = nil
        withheldHistory[id] = nil
        deferredDrafts[id] = nil
        pendingOwners[id] = nil
        replacedSources.remove(id)
        matchedCacheIDs.remove(id)
        checkedSources[id] = nil
        // Flush unrelated in-flight readings, then prune only this ID from
        // the durable cache and history through the restartable journal.
        flushReadings()
        retryCleanup()
        if profiles.isEmpty { lastRefreshAt = nil }
        if isDemoMode { changeDemoMode() }
        return true
    }

    private static let cleanupMessage = "Cleanup is unfinished. Check Keychain access and storage permissions, then retry."

    func stageCredential(_ key: String) throws -> ProfileStore.StagedKey {
        guard canSaveProfiles else { throw AccountConnection.Failure(Self.accountReadError) }
        do {
            return try profileStore.stageCredential(key, allowEmpty: profiles.isEmpty)
        } catch {
            throw AccountConnection.Failure("Couldn’t prepare a safe connection save. Check account storage and permissions.")
        }
    }

    func finishCredential(_ stage: ProfileStore.StagedKey, rollback: ((String) -> Bool)? = nil) {
        guard (try? profileStore.finishCredential(stage, rollback: rollback)) == true else {
            // A cancelled sheet may already be closed. Keep recovery visible in Settings.
            hasPendingCleanup = true
            cleanupError = Self.cleanupMessage
            return
        }
    }

    public func retryCleanup() {
        do {
            hasPendingCleanup = try !profileStore.retryCleanup(history: historyStore, deleteToken: deleteToken)
        } catch {
            hasPendingCleanup = true
        }
        // A pending credential or file must not hide another file's recovery.
        if isRefreshing { recoverReadingStores() } else { flushReadings() }
        cleanupError = hasPendingCleanup ? Self.cleanupMessage : nil
    }

    public func togglePin(for id: UUID) {
        guard let index = profiles.firstIndex(where: { $0.id == id && $0.isEnabled }) else { return }
        var updated = profiles
        updated[index].isPinnedToMenuBar.toggle()
        persist(updated, preferring: updated[index])
    }

    public func moveProfiles(from source: IndexSet, to destination: Int) {
        guard !source.isEmpty, source.allSatisfy(profiles.indices.contains),
              (0...profiles.count).contains(destination) else { return }
        let moving = source.map { profiles[$0] }
        var updated = profiles
        for index in source.reversed() { updated.remove(at: index) }
        updated.insert(contentsOf: moving, at: destination - source.filter { $0 < destination }.count)
        persist(updated)
    }

    @discardableResult
    public func importProfiles(_ selected: [AccountProfile]) -> Int {
        guard !isDemoMode else { return 0 }
        let merged = AccountDiscovery.merge(discovered: selected, into: profiles)
        let additions = merged.dropFirst(profiles.count)
        guard !additions.isEmpty, persist(merged) else { return 0 }
        beginBatch(Array(additions))
        return additions.count
    }

    private static func normalized(_ proposed: [AccountProfile], preferring preferred: AccountProfile? = nil) -> [AccountProfile] {
        let pin: UUID?
        if let preferred, preferred.isPinnedToMenuBar && preferred.isEnabled {
            pin = preferred.id
        } else {
            pin = proposed.first(where: { $0.isEnabled && $0.isPinnedToMenuBar })?.id
        }
        return proposed.enumerated().map { index, item in
            var profile = item
            profile.sortOrder = index
            profile.isPinnedToMenuBar = profile.id == pin
            return profile
        }
    }

    private static let profileConflict = "Accounts changed on disk. Quit and reopen ShadowTracker to load those changes before editing."

    /// Commit the proposed list before modifying the visible list or removing credentials.
    @discardableResult
    private func persist(_ proposed: [AccountProfile], preferring preferred: AccountProfile? = nil,
                         retiring: AccountProfile? = nil) -> Bool {
        guard !isDemoMode else { return false }
        guard canSaveProfiles else {
            accountError = Self.accountReadError
            return false
        }
        let updated = Self.normalized(proposed, preferring: preferred)
        do {
            try profileStore.saveProfiles(updated, retiring: retiring, expected: persistedProfiles)
            persistedProfiles = updated
        } catch is ProfileStore.Conflict {
            accountError = Self.profileConflict
            return false
        } catch {
            accountError = "Couldn’t save accounts.json. The account list hasn’t changed. Check storage and permissions."
            return false
        }
        let oldPin = profiles.first(where: \.isPinnedToMenuBar)?.id
        let newPin = updated.first(where: \.isPinnedToMenuBar)?.id
        let hadEnabled = profiles.contains(where: \.isEnabled)
        fingerprints.removeAll(keepingCapacity: true)
        identities.removeAll(keepingCapacity: true)
        profiles = updated
        if oldPin != newPin {
            if newPin != nil {
                settings.menuBarStyle = .iconAndPinned
            } else if settings.menuBarStyle == .iconAndPinned {
                settings.menuBarStyle = .iconAndLowest
            }
        }
        if hadEnabled != profiles.contains(where: \.isEnabled) { restartTimer() }
        return true
    }

    // MARK: - Presentation

    public var isDemoMode: Bool {
        settings.forceDemoMode || (profiles.isEmpty && settings.showDemoDataWhenEmpty)
    }

    public var displayedProfiles: [AccountProfile] {
        isDemoMode ? demoProfiles : profiles.filter(\.isEnabled)
    }

    /// A failed edit may delay future requests. Present the wait without
    /// attributing that failed edit to the saved account's last check.
    public var dashboardReadings: [UUID: UsageSnapshot] {
        guard !isDemoMode, !deferredDrafts.isEmpty else { return snapshots }
        var visible = snapshots
        for profile in profiles where profile.isEnabled {
            guard let wait = deferredDrafts[profile.id], wait.provider == profile.provider else { continue }
            if visible[profile.id] == nil { visible[profile.id] = wait }
            else if let until = wait.retryAfter, until > Date() { visible[profile.id]?.retryAfter = until }
        }
        return visible
    }

    private var headline: (AccountProfile, QuotaWindow)? {
        let now = Date()
        let pinnedOnly = settings.menuBarStyle == .iconAndPinned
        return displayedProfiles.compactMap { profile -> (AccountProfile, QuotaWindow)? in
            guard !pinnedOnly || profile.isPinnedToMenuBar,
                  let window = snapshots[profile.id]?.currentWindow(now: now) else { return nil }
            return (profile, window)
        }.max { $0.1.usedPercent < $1.1.usedPercent }
    }

    public func dashboardTitle(for profile: AccountProfile) -> String {
        DashboardAccount.titles(displayedProfiles, privateMode: settings.privateDashboard)[profile.id]
            ?? (settings.privateDashboard ? profile.provider.displayName : profile.label)
    }

    public var menuBarProfile: AccountProfile? { headline?.0 }

    public var menuBarSummary: (usedPercent: Double, zone: PaceZone, label: String?) {
        guard let (_, window) = headline else { return (0, .healthy, nil) }
        let value = settings.percentageMode == .remaining ? window.remainingPercent : window.usedPercent
        return (window.usedPercent, PaceCalculator.assess(window: window).zone, QuotaPresentation.number(value))
    }

    // MARK: - Preview

    private func changeDemoMode() {
        if isDemoMode, liveData == nil {
            cancelRequests()
            liveData = (snapshots, history, lastRefreshAt)
            lastRefreshAt = nil
            loadDemoData()
        } else if !isDemoMode, let saved = liveData {
            snapshots = saved.snapshots
            history = saved.history
            lastRefreshAt = saved.checked
            demoProfiles = []
            liveData = nil
            flushReadings()
            if isRunning { refreshEnabledProfiles() }
        }
        restartTimer()
    }

    private func loadDemoData() {
        var snapshots: [UUID: UsageSnapshot] = [:]
        var history: [UUID: [UsageSample]] = [:]
        let now = Date()
        let p1 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111101")!,
            provider: .codex,
            label: "Codex · Work",
            accountIdentifier: "alex@studio.example",
            authSource: .customDirectory(path: "~/.codex-work"),
            isPinnedToMenuBar: true,
            sortOrder: 0
        )
        let p2 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111102")!,
            provider: .codex,
            label: "Codex · Personal",
            accountIdentifier: "alex.personal@example.com",
            authSource: .customDirectory(path: "~/.codex-personal"),
            sortOrder: 1
        )
        let p3 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111103")!,
            provider: .claude,
            label: "Claude · Max",
            accountIdentifier: "alex@studio.example",
            authSource: .autoDetect,
            sortOrder: 2
        )
        let p4 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111104")!,
            provider: .antigravity,
            label: "Antigravity · Main",
            accountIdentifier: "alex@example.com",
            authSource: .multiAccountFile(path: "~/.antigravity_cockpit/credentials.json", accountKey: "alex@example.com"),
            sortOrder: 3
        )
        let p5 = AccountProfile(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111105")!,
            provider: .grok,
            label: "Grok · SuperGrok",
            accountIdentifier: "alex@code.example",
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
                QuotaWindow(id: "grok-monthly", title: "Monthly Cap", usedPercent: 36, windowDurationSeconds: 30 * 86_400, resetsAt: now.addingTimeInterval(14 * 86_400), detail: "$18.00 / $50.00"),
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
                let ts = now.addingTimeInterval(-Double(values.count - 1 - idx) * 1200)
                let zone: PaceZone = val >= 80 ? .critical : (val >= 60 ? .warning : .healthy)
                return UsageSample(timestamp: ts, primaryUsedPercent: val, paceZone: zone)
            }
        }
        self.snapshots = snapshots
        self.history = history
    }
}

/// Cancellation can return control to the editor before a provider has actually
/// stopped. Keep its place until fetchUsage returns. Unrelated IDs run in parallel.
@MainActor
private final class AccountProbeQueue {
    private var waiting: [UUID: [CheckedContinuation<Void, Never>]] = [:]

    func acquire(_ id: UUID) async {
        if waiting[id] == nil {
            waiting[id] = []
        } else {
            await withCheckedContinuation { waiting[id]?.append($0) }
        }
    }

    func release(_ id: UUID) {
        if waiting[id]?.isEmpty == false {
            waiting[id]?.removeFirst().resume()
        } else {
            waiting[id] = nil
        }
    }
}
