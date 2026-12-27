import Combine
import Foundation

/// Main-actor coordinator. Each saved account has at most one outstanding probe.
/// The first run is inert until the user signs in or explicitly imports accounts.
@MainActor
public final class UsageMonitorEngine: ObservableObject {
    @Published public private(set) var profiles: [AccountProfile]
    @Published public private(set) var snapshots: [UUID: UsageSnapshot] = [:]
    @Published public private(set) var history: [UUID: [UsageSample]] = [:]
    @Published public private(set) var persistenceError: String?
    @Published public private(set) var hasPendingCleanup = false
    @Published public private(set) var isRefreshing: Bool = false
    @Published public private(set) var lastRefreshAt: Date?
    @Published public var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            do {
                try profileStore.saveSettings(settings)
            } catch {
                persistenceError = "Settings couldn’t be saved. Changes will apply only until you quit."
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
    private let probeQueue = AccountProbeQueue()
    private var pendingCacheWrite = false
    private var pendingHistoryWrite = false
    private var canSaveProfiles = true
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
            profiles = Self.normalized(try profileStore.readProfiles())
        } catch {
            profiles = []
            canSaveProfiles = false
            errors.append(Self.accountReadError)
        }

        cacheNeedsReload = true
        historyNeedsReload = true
        recoverReadingStores()
        if cacheNeedsReload { errors.append("Couldn’t read snapshot_cache.json. Restore it to resume saving readings.") }
        if historyNeedsReload { errors.append("Couldn’t read history_48h.json. Restore it to resume saving trends.") }
        let now = Date()
        lastRefreshAt = snapshots.values.map { $0.checkedAt ?? $0.fetchedAt }.filter { $0 <= now }.max()
        persistenceError = errors.isEmpty ? nil : errors.joined(separator: " ")
        retryCleanup()
        if isDemoMode { changeDemoMode() }
    }

    // An unreadable map is not an empty map. Reconcile restored files with any
    // successful checks made while storage was unavailable before the next save.
    private func recoverReadingStores() {
        guard liveData == nil, cacheNeedsReload || historyNeedsReload else { return }
        let accounts = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })
        if cacheNeedsReload, let saved = try? historyStore.readCachedSnapshots() {
            for (id, item) in saved {
                guard let profile = accounts[id], item.sourceLabel != "Demo" else { continue }
                guard profile.hasBoundCredential, profile.provider == item.provider,
                      UsageRequest.checkingIdentity(item, for: profile) == item else {
                    excludedHistory.insert(id)
                    pendingHistoryWrite = true
                    history.removeValue(forKey: id)
                    continue
                }
                if snapshots[id] == nil { snapshots[id] = item }
            }
            cacheNeedsReload = false
        }
        if historyNeedsReload, let saved = try? historyStore.readHistory() {
            for (id, samples) in saved where accounts[id] != nil && !excludedHistory.contains(id) {
                let newer = history[id] ?? []
                let first = newer.first?.bucket ?? .infinity
                history[id] = Array((samples.filter { $0.bucket < first } + newer).suffix(144))
            }
            historyNeedsReload = false
        }
    }

    private static let accountReadError = "Couldn’t read accounts.json. Your file is untouched. Restore it and reopen ShadowTracker before editing accounts."

    deinit {
        retentionTask?.cancel()
        timerTask?.cancel()
        for task in requests.values { task.cancel() }
    }

    public func dismissPersistenceError() { persistenceError = nil }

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
        for profile in profiles where profile.isEnabled {
            // A failed request can leave an old reading. Avoid retrying on every click.
            if let reading = snapshots[profile.id] {
                let checked = reading.checkedAt ?? reading.fetchedAt
                if checked <= now,
                   now.timeIntervalSince(checked) < maxAge { continue }
            }
            enqueue(profile)
        }
    }

    // A paused profile still ages out. Sleep until the oldest sample expires,
    // independently of network polling, without writing on idle ticks.
    private func scheduleExpiry() {
        retentionTask?.cancel()
        guard isRunning, let oldest = (liveData?.history ?? history).values.compactMap({ $0.first?.timestamp }).min() else { return }
        let delay = min(172_800, max(1, oldest.timeIntervalSinceNow + 172_801))
        retentionTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            self?.expireHistory()
        }
    }

    func expireHistory(now: Date = Date()) {
        let current = liveData?.history ?? history
        let pruned = current.compactMapValues { samples -> [UsageSample]? in
            let recent = samples.filter { now.timeIntervalSince($0.timestamp) <= 172_800 }
            return recent.isEmpty ? nil : recent
        }
        if current != pruned {
            if liveData != nil { liveData?.history = pruned } else { history = pruned }
            if historyNeedsReload || !historyStore.saveHistory(pruned) {
                pendingHistoryWrite = true
                persistenceError = "Couldn’t remove expired readings. Check storage and permissions."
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
        for profile in profiles { enqueue(profile) }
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
        let queue = probeQueue
        let task = Task<UsageSnapshot?, Never> { [weak self] in
            await queue.acquire(current.id)
            defer { queue.release(current.id) }
            guard !Task.isCancelled else { return nil }
            let raw = await probe.fetchUsage(for: current)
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
            let result = self.checkedReading(raw, for: current)
            self.record(result, checkedAt: Date())
            return result
        }
        requests[current.id] = task
        if !isRefreshing { isRefreshing = true }
        return task
    }

    private func cancelRequests() {
        for task in requests.values { task.cancel() }
        requests.removeAll()
        isRefreshing = false
        flushReadings()
    }

    private func invalidateRequest(for id: UUID) {
        requests.removeValue(forKey: id)?.cancel()
        isRefreshing = !requests.isEmpty
    }

    private func checkedReading(_ raw: UsageSnapshot, for profile: AccountProfile) -> UsageSnapshot {
        guard raw.accountID == profile.id, raw.provider == profile.provider else {
            return UsageSnapshot(accountID: profile.id, provider: profile.provider,
                                 state: .error(message: "Couldn’t match this reading to the account. Try refreshing."))
        }
        // Local CLI folders don't necessarily have a known email at import.
        // Keep their first reported identity across retries, sign-out, and relaunch.
        var expected = profile
        if expected.accountIdentifier?.contains("@") != true,
           let email = snapshots[profile.id]?.accountEmail, email.contains("@") {
            expected.accountIdentifier = email
        }
        var checked = UsageRequest.checkingIdentity(raw, for: expected)
        if let email = expected.accountIdentifier, email.contains("@") {
            checked.accountEmail = email
        }
        return checked
    }

    private func record(_ result: UsageSnapshot, checkedAt: Date? = nil) {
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
        if let checkedAt { snapshot.checkedAt = checkedAt }
        snapshots[id] = snapshot
        lastRefreshAt = snapshot.checkedAt ?? Date()
        pendingCacheWrite = true
        if let primary = snapshot.currentWindow(),
           (history[id]?.last?.timestamp ?? .distantPast) < snapshot.fetchedAt {

            historyStore.recordSample(
                accountID: id,
                usedPercent: primary.usedPercent,
                paceZone: PaceCalculator.assess(window: primary).zone,
                now: snapshot.fetchedAt,
                into: &history,
                persist: false
            )
            pendingHistoryWrite = true
        }
    }

    /// Save the full account dictionaries once per batch, not once per response.
    private func flushReadings() {
        guard liveData == nil else { return }
        recoverReadingStores()
        if pendingHistoryWrite {
            pendingHistoryWrite = historyNeedsReload || !historyStore.saveHistory(history)
            scheduleExpiry()
        }
        // Keep evidence of a mismatched identity until its old trend has been
        // durably removed. Otherwise a failed poll + relaunch could reattach it.
        if !pendingHistoryWrite { excludedHistory.removeAll() }
        if pendingCacheWrite && excludedHistory.isEmpty {
            pendingCacheWrite = cacheNeedsReload || !historyStore.saveCachedSnapshots(snapshots)
        }
        if pendingCacheWrite || pendingHistoryWrite {
            persistenceError = "Some readings couldn’t be saved. Check available storage and refresh."
        }
    }

    // MARK: - Verification

    /// A draft must never replace a saved account's readings or history, even
    /// during an edit with the same ID. Carry task-local credentials to the probe.
    public func verifyDraft(_ profile: AccountProfile) async -> AccountVerificationResult {
        guard !isDemoMode, !Task.isCancelled, let probe = probes[profile.provider] else {
            return unavailable(profile)
        }
        await probeQueue.acquire(profile.id)
        defer { probeQueue.release(profile.id) }
        guard !isDemoMode, !Task.isCancelled else { return unavailable(profile) }
        let snapshot = await probe.fetchUsage(for: profile)
        guard !isDemoMode, !Task.isCancelled, snapshot.accountID == profile.id,
              snapshot.provider == profile.provider else { return unavailable(profile) }
        return verification(for: profile, snapshot: snapshot)
    }

    public func verifyAccount(_ profile: AccountProfile) async -> AccountVerificationResult {
        guard profiles.contains(profile) else { return await verifyDraft(profile) }
        guard !Task.isCancelled, let snapshot = await enqueue(profile)?.value,
              !Task.isCancelled, let idx = profiles.firstIndex(of: profile) else { return unavailable(profile) }
        let result = verification(for: profile, snapshot: snapshot)
        if result.isVerified, let email = snapshot.accountEmail, !email.isEmpty,
           (profile.accountIdentifier ?? "").isEmpty {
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
            let parts = [
                snapshot.accountEmail ?? profile.accountIdentifier,
                snapshot.planName,
                snapshot.windows.isEmpty ? nil : "\(snapshot.windows.count) quota window\(snapshot.windows.count == 1 ? "" : "s")",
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
              persist(profiles + [profile], preferring: profile) else { return false }
        connect(profile, snapshot: verifiedSnapshot)
        return true
    }

    @discardableResult
    public func updateProfile(_ profile: AccountProfile, verifiedSnapshot: UsageSnapshot? = nil) -> Bool {
        guard !isDemoMode, let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return false }
        var updated = profiles
        let previous = updated[index]
        updated[index] = profile
        guard previous.provider == profile.provider else { return false }
        let changed = previous.authSource != profile.authSource
            || previous.accountIdentifier != profile.accountIdentifier
        if changed {
            // Clear the prior identity's disk readings before making the new
            // credentials authoritative. A failed save must not mix accounts.
            recoverReadingStores()
            guard !cacheNeedsReload, !historyNeedsReload else {
                persistenceError = "Restore the unreadable usage files before replacing this account."
                return false
            }
            guard historyStore.saveCachedSnapshots(snapshots.filter { $0.key != profile.id }),
                  historyStore.saveHistory(history.filter { $0.key != profile.id }) else {
                historyStore.saveCachedSnapshots(snapshots)
                persistenceError = "Couldn’t clear the previous readings. The account hasn’t changed."
                return false
            }
        }
        guard persist(updated, preferring: profile, retiring: changed ? previous : nil) else {
            if changed {
                historyStore.saveCachedSnapshots(snapshots)
                historyStore.saveHistory(history)
            }
            return false
        }
        if changed || !profile.isEnabled || verifiedSnapshot != nil {
            invalidateRequest(for: profile.id)
        }
        if changed {
            snapshots.removeValue(forKey: profile.id)
            history.removeValue(forKey: profile.id)
            retryCleanup()
        }
        if changed || !previous.isEnabled || verifiedSnapshot != nil { connect(profile, snapshot: verifiedSnapshot) }
        if !isRefreshing { flushReadings() }
        return true
    }

    private func connect(_ profile: AccountProfile, snapshot: UsageSnapshot?) {
        guard profile.isEnabled else { return }
        if let snapshot, snapshot.accountID == profile.id, snapshot.provider == profile.provider, snapshot.state == .ok {
            record(snapshot)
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
        // Flush unrelated in-flight readings, then prune only this ID from
        // the durable cache and history through the restartable journal.
        flushReadings()
        retryCleanup()
        if profiles.isEmpty { lastRefreshAt = nil }
        if isDemoMode { changeDemoMode() }
        return true
    }

    private static let cleanupError = "Cleanup is unfinished. Check Keychain access and storage permissions, then retry."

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
            if persistenceError == nil { persistenceError = Self.cleanupError }
            return
        }
    }

    public func retryCleanup() {
        do {
            hasPendingCleanup = try !profileStore.retryCleanup(history: historyStore, deleteToken: deleteToken)
            if !hasPendingCleanup { recoverReadingStores() }
        } catch {
            hasPendingCleanup = true
        }
        if hasPendingCleanup {
            if persistenceError == nil || persistenceError == Self.cleanupError {
                persistenceError = Self.cleanupError
            }
        } else if persistenceError == Self.cleanupError {
            persistenceError = nil
        }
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
        for profile in additions { enqueue(profile) }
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

    /// Commit the proposed list before modifying the visible list or removing credentials.
    @discardableResult
    private func persist(_ proposed: [AccountProfile], preferring preferred: AccountProfile? = nil,
                         retiring: AccountProfile? = nil) -> Bool {
        guard !isDemoMode else { return false }
        guard canSaveProfiles else {
            persistenceError = Self.accountReadError
            return false
        }
        let updated = Self.normalized(proposed, preferring: preferred)
        do {
            try profileStore.saveProfiles(updated, retiring: retiring, expected: profiles)
        } catch {
            persistenceError = "Couldn’t save accounts.json. The account list hasn’t changed. Check storage and permissions."
            return false
        }
        let oldPin = profiles.first(where: \.isPinnedToMenuBar)?.id
        let newPin = updated.first(where: \.isPinnedToMenuBar)?.id
        let hadEnabled = profiles.contains(where: \.isEnabled)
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
