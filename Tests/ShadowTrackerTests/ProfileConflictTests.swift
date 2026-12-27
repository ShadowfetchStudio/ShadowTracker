import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor
final class ProfileConflictTests: XCTestCase {
    private struct Probe: ProviderProbe {
        let kind: ProviderKind
        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            UsageSnapshot(accountID: profile.id, provider: kind, accountEmail: "work@example.test",
                          windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 42)])
        }
    }

    private let work = AccountProfile(provider: .codex, label: "Work", authSource: .customDirectory(path: "/fixture/work"))
    private let other = AccountProfile(provider: .codex, label: "Other", authSource: .customDirectory(path: "/fixture/other"),
                                        isEnabled: false, sortOrder: 1)

    private func fixture(_ profiles: [AccountProfile]) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("profile-conflict-\(UUID())")
        try ProfileStore(baseDirectory: root).saveProfiles(profiles)
        addTeardownBlock { try FileManager.default.removeItem(at: root) }
        // An unreadable cache causes the next successful probe to bind its owner.
        try Data("[".utf8).write(to: root.appendingPathComponent("snapshot_cache.json"))
        return root
    }

    private func open(_ root: URL) -> UsageMonitorEngine {
        UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                           historyStore: UsageHistoryStore(baseDirectory: root),
                           probes: [.codex: Probe(kind: .codex), .muse: Probe(kind: .muse)],
                           deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
    }

    func testPinAfterBindingCannotUndoIndependentRenameReorderOrSiblingIdentity() async throws {
        let root = try fixture([work, other])
        let stale = open(root)
        let independent = ProfileStore(baseDirectory: root)
        var renamed = work
        renamed.label = "Repaired"
        renamed.sortOrder = 1
        var sibling = other
        sibling.accountIdentifier = "other@example.test"
        sibling.sortOrder = 0
        try independent.saveProfiles([sibling, renamed])

        await stale.refreshAll()
        renamed.accountIdentifier = "work@example.test"
        XCTAssertEqual(try independent.readProfiles(), [sibling, renamed])
        let file = root.appendingPathComponent("accounts.json")
        let repaired = try Data(contentsOf: file)
        stale.togglePin(for: work.id)
        XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
        XCTAssertFalse(stale.profiles.contains(where: \.isPinnedToMenuBar))
        XCTAssertEqual(try Data(contentsOf: file), repaired)
        stale.stop()

        let current = open(root)
        XCTAssertEqual(current.profiles, [sibling, renamed])
        current.togglePin(for: work.id)
        renamed.isPinnedToMenuBar = true
        XCTAssertEqual(open(root).profiles, [sibling, renamed])
    }

    func testStaleEditAndDeletionCannotReplaceIndependentlyRepairedEmail() async throws {
        let root = try fixture([work, other])
        let stale = open(root)
        let independent = ProfileStore(baseDirectory: root)
        var repaired = work
        repaired.accountIdentifier = "personal@example.test"
        try independent.saveProfiles([repaired, other])
        await stale.refreshAll()

        var edit = other
        edit.notes = "An unrelated change"
        XCTAssertFalse(stale.updateProfile(edit))
        stale.togglePin(for: work.id)
        XCTAssertFalse(stale.deleteProfile(id: work.id))
        XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
        stale.stop()
        XCTAssertEqual(try independent.readProfiles(), [repaired, other])
        XCTAssertEqual(open(root).profiles, [repaired, other])
    }

    func testLegacyMuseNormalizationAndOwnBindingPermitConsecutiveEdits() async throws {
        let primary = AccountProfile(provider: .muse, label: "Work", authSource: .customDirectory(path: "/fixture/muse"),
                                     isPinnedToMenuBar: true, sortOrder: 12)
        let alias = AccountProfile(provider: .muse, label: "Alias",
                                   authSource: .cliProfile(executablePath: nil, environment: ["MUSE_HOME": "/fixture/muse/"]),
                                   isPinnedToMenuBar: true, sortOrder: 44)
        let root = try fixture([alias, primary])
        try await AccountDiscovery.$defaultMuseExecutable.withValue({ "/fixture/muse-executable" }) {
            let engine = open(root)
            XCTAssertEqual(engine.profiles.map(\.id), [primary.id, alias.id])
            XCTAssertEqual(engine.profiles.map(\.isEnabled), [true, false])
            await engine.refreshAll()
            XCTAssertEqual(engine.profiles.first?.accountIdentifier, "work@example.test")
            engine.togglePin(for: primary.id)
            XCTAssertFalse(engine.profiles.contains(where: \.isPinnedToMenuBar))
            engine.moveProfiles(from: IndexSet(integer: 1), to: 0)
            var edited = try XCTUnwrap(engine.profiles.first { $0.id == primary.id })
            edited.label = "Renamed locally"
            XCTAssertTrue(engine.updateProfile(edited))
            XCTAssertEqual(engine.profiles.map(\.id), [alias.id, primary.id])
            XCTAssertEqual(engine.profiles.map(\.sortOrder), [0, 1])
            XCTAssertEqual(engine.profiles.map(\.isEnabled), [false, true])
            XCTAssertEqual(try ProfileStore(baseDirectory: root).readProfiles(), engine.profiles)
            XCTAssertEqual(open(root).profiles, engine.profiles)
        }
    }

    func testDeniedOwnerBindingKeepsPrivateFallbackAndAllowsPinAfterRepair() async throws {
        let root = try fixture([work, other])
        let engine = open(root)
        let journal = root.appendingPathComponent("pending_cleanup.json")
        let owners = root.appendingPathComponent("pending_owners.json")
        let store = ProfileStore(baseDirectory: root)
        try Data("[".utf8).write(to: journal)
        await engine.refreshAll()
        XCTAssertEqual(try store.readProfiles(), [work, other])
        XCTAssertEqual(try store.readPendingOwners()[work.id]?.identifier, "work@example.test")
        let attributes = try FileManager.default.attributesOfItem(atPath: owners.path)
        XCTAssertEqual((attributes[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        try FileManager.default.removeItem(at: journal)
        engine.retryCleanup()
        XCTAssertTrue(try store.readPendingOwners().isEmpty)
        engine.togglePin(for: work.id)
        var expected = work
        expected.accountIdentifier = "work@example.test"
        expected.isPinnedToMenuBar = true
        XCTAssertEqual(try store.readProfiles(), [expected, other])
        XCTAssertEqual(open(root).profiles, [expected, other])
    }
}

extension ProfileConflictTests {
    private func snapshot(_ account: AccountProfile, _ percent: Double, age: TimeInterval = 0) -> UsageSnapshot {
        var result = UsageSnapshot(accountID: account.id, provider: account.provider, accountEmail: account.accountIdentifier,
                      windows: [QuotaWindow(id: "day", title: "Day", usedPercent: percent)],
                      fetchedAt: Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - age))
        result.sourceFingerprint = account.authSource.readingFingerprint
        return result
    }

    private func samples(_ amounts: [Double], for account: AccountProfile, age: TimeInterval = 0) -> [UsageSample] {
        let latest = floor(Date().timeIntervalSince1970) - age
        var series = amounts.enumerated().map { index, amount in
            let observed = latest - Double(amounts.count - index - 1) * 3600
            return UsageSample(timestamp: Date(timeIntervalSince1970: observed), primaryUsedPercent: amount,
                               paceZone: .healthy)
        }
        if let last = series.indices.last {
            series[last].seriesSource = account.authSource.readingFingerprint
            series[last].seriesIdentity = account.readingIdentity
        }
        return series
    }

    private func files(_ root: URL) throws -> [String: Data] {
        var bytes = [String: Data]()
        for name in ["accounts.json", "snapshot_cache.json", "history_48h.json"] {
            bytes[name] = try Data(contentsOf: root.appendingPathComponent(name))
        }
        return bytes
    }

    private func siblingFixture() async throws -> (URL, UsageMonitorEngine, AccountProfile) {
        let root = try fixture([work, other])
        let disk = UsageHistoryStore(baseDirectory: root)
        XCTAssertTrue(disk.saveHistory([other.id: samples([55], for: other, age: 10800)]))
        let engine = open(root)
        await engine.refreshAll()
        let bound = try XCTUnwrap(engine.profiles.first)
        XCTAssertEqual(bound.accountIdentifier, "work@example.test")
        XCTAssertTrue(disk.saveCachedSnapshots([other.id: snapshot(other, 55, age: 10800)]))
        engine.retryCleanup()
        XCTAssertEqual(engine.snapshots[other.id]?.primaryWindow?.usedPercent, 55)
        XCTAssertEqual(engine.history[other.id]?.map(\.primaryUsedPercent), [55])
        var cache = try disk.readCachedSnapshots()
        cache[other.id] = snapshot(other, 78)
        XCTAssertTrue(disk.saveCachedSnapshots(cache))
        var trends = try disk.readHistory()
        trends[other.id] = samples([55, 61, 68, 78], for: other)
        XCTAssertTrue(disk.saveHistory(trends))
        return (root, engine, bound)
    }

    private func checkSibling(_ engine: UsageMonitorEngine, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(engine.snapshots[other.id]?.primaryWindow?.usedPercent, 78, file: file, line: line)
        XCTAssertEqual(engine.history[other.id]?.map(\.primaryUsedPercent), [55, 61, 68, 78], file: file, line: line)
    }

    func testRejectedReconnectPreservesThreeFilesAndNewerSiblingAcrossTwoRestarts() async throws {
        let credentials: [ProbeCredentials?] = [
            nil,
            .manualToken(id: work.id, provider: .codex, token: "fixture"),
            .webSession(id: work.id, provider: .codex,
                        payload: .init(accessToken: "fixture", provider: .codex))
        ]
        for credential in credentials {
            let (root, stale, bound) = try await siblingFixture()
            var edited = bound
            edited.authSource = .customDirectory(path: "/fixture/changed")
            var repaired = other
            repaired.notes = "Independent edit"
            try ProfileStore(baseDirectory: root).saveProfiles([bound, repaired])
            let before = try files(root)
            var writes = [String]()
            var removals = [String]()
            let connection = AccountConnection(engine: stale, storage: .init(
                write: { _, key in writes.append(key); return true },
                remove: { key in removals.append(key); return true }
            ))
            do {
                _ = try await connection.save(edited, replacing: bound, credential: credential)
                XCTFail("A stale connection must not commit")
            } catch is AccountConnection.Failure {}
            XCTAssertEqual(writes.count, credential == nil ? 0 : 1)
            XCTAssertEqual(removals, writes)
            XCTAssertFalse(stale.hasPendingCleanup)
            XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
            XCTAssertEqual(try files(root), before)
            stale.stop()
            for _ in 0..<2 {
                let reopened = open(root)
                XCTAssertEqual(reopened.profiles, [bound, repaired])
                checkSibling(reopened)
                reopened.stop()
                XCTAssertEqual(try files(root), before)
            }
        }
    }

    func testStaleThirdFolderCannotOverwriteNewerQuotaUnderSameID() async throws {
        let original = AccountProfile(provider: .claude, label: "Work", authSource: .customDirectory(path: "/fixture/work"))
        let root = try fixture([original])
        let disk = UsageHistoryStore(baseDirectory: root)
        XCTAssertTrue(disk.saveCachedSnapshots([original.id: snapshot(original, 11)]))
        XCTAssertTrue(disk.saveHistory([original.id: samples([11], for: original)]))
        let stale = open(root)
        let newer = open(root)
        var personal = original
        personal.label = "Personal"
        personal.authSource = .customDirectory(path: "/fixture/personal")
        XCTAssertTrue(newer.updateProfile(personal, verifiedSnapshot: snapshot(personal, 91)))
        newer.stop()
        let before = try files(root)
        var third = original
        third.authSource = .customDirectory(path: "/fixture/third")
        XCTAssertFalse(stale.updateProfile(third, verifiedSnapshot: snapshot(third, 42)))
        stale.stop()
        XCTAssertEqual(try files(root), before)
        for _ in 0..<2 {
            let reopened = open(root)
            XCTAssertEqual(reopened.profiles, [personal])
            XCTAssertEqual(reopened.menuBarSummary.label, "9%")
            XCTAssertEqual(reopened.history[original.id]?.map(\.primaryUsedPercent), [91])
            reopened.stop()
            XCTAssertEqual(try files(root), before)
        }
    }

    func testSuccessfulReconnectKeepsNewerDiskReadingAndTrendForPausedSibling() async throws {
        let (root, engine, bound) = try await siblingFixture()
        var edited = bound
        edited.authSource = .customDirectory(path: "/fixture/changed")
        XCTAssertTrue(engine.updateProfile(edited, verifiedSnapshot: snapshot(edited, 28)))
        checkSibling(engine)
        engine.stop()
        for _ in 0..<2 {
            let reopened = open(root)
            XCTAssertEqual(reopened.profiles.first, edited)
            XCTAssertEqual(reopened.history[edited.id]?.map(\.primaryUsedPercent), [28])
            checkSibling(reopened)
            reopened.stop()
        }
    }
}

extension ProfileConflictTests {
    func testFailedCommitRestoresExactDiskBytesAndPrivateModeForBothReadingFiles() async throws {
        let (root, _, bound) = try await siblingFixture()
        let journal = root.appendingPathComponent("pending_cleanup.json")
        // The profile write checks its journal again after the reading changes.
        // Deny just that check to require rollback after both files were saved.
        let failing = UsageHistoryStore(baseDirectory: root, didSaveHistory: {
            do { try Data("[".utf8).write(to: journal) }
            catch { XCTFail("Could not inject commit denial") }
        })
        let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                                        historyStore: failing, probes: [:],
                                        deleteToken: { _ in XCTFail("Unexpected credential operation"); return false })
        let before = try files(root)
        var edited = bound
        edited.authSource = .customDirectory(path: "/fixture/replaced")
        XCTAssertFalse(engine.updateProfile(edited, verifiedSnapshot: snapshot(edited, 21)))
        XCTAssertEqual(try Data(contentsOf: journal), Data("[".utf8))
        XCTAssertEqual(try files(root), before)
        XCTAssertEqual(engine.profiles.first, bound)
        for path in ["snapshot_cache.json", "history_48h.json"] {
            let attrs = try FileManager.default.attributesOfItem(atPath: root.appendingPathComponent(path).path)
            XCTAssertEqual((attrs[.posixPermissions] as? NSNumber)?.intValue, 0o600)
        }
        try FileManager.default.removeItem(at: journal)
        engine.stop()
        for _ in 0..<2 {
            let reopened = open(root)
            checkSibling(reopened)
            reopened.stop()
            XCTAssertEqual(try files(root), before)
        }
    }

    private actor DelayedProbe: ProviderProbe {
        let kind: ProviderKind
        let blocked: UUID
        let reading: UsageSnapshot?
        var waiting = false
        private var resume: CheckedContinuation<Void, Never>?

        init(blocked: UUID, reading: UsageSnapshot? = nil) {
            self.blocked = blocked
            self.reading = reading
            self.kind = reading?.provider ?? .codex
        }

        func fetchUsage(for profile: AccountProfile) async -> UsageSnapshot {
            if profile.id == blocked {
                waiting = true
                await withCheckedContinuation { resume = $0 }
            }
            if let reading, reading.accountID == profile.id { return reading }
            return UsageSnapshot(accountID: profile.id, provider: kind,
                                 windows: [QuotaWindow(id: "day", title: "Day", usedPercent: 65)])
        }

        func release() {
            resume?.resume()
            resume = nil
        }
    }

    func testSuccessfulReconnectKeepsUnflushedSiblingWhileBatchIsInFlight() async throws {
        var sibling = other
        sibling.isEnabled = true
        let root = try fixture([work, sibling])
        let disk = UsageHistoryStore(baseDirectory: root)
        XCTAssertTrue(disk.saveHistory([sibling.id: samples([22], for: sibling, age: 7200)]))
        XCTAssertTrue(disk.saveCachedSnapshots([sibling.id: snapshot(sibling, 22, age: 7200)]))
        let probe = DelayedProbe(blocked: work.id)
        let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root), historyStore: disk,
                                        probes: [.codex: probe], deleteToken: { _ in false })
        let batch = Task { await engine.refreshAll() }
        let deadline = ContinuousClock.now + .seconds(2)
        while ContinuousClock.now < deadline {
            if await probe.waiting, engine.snapshots[sibling.id]?.primaryWindow?.usedPercent == 65 { break }
            await Task.yield()
        }
        XCTAssertEqual(engine.history[sibling.id]?.map(\.primaryUsedPercent), [22, 65])
        XCTAssertEqual(try disk.readHistory()[sibling.id]?.map(\.primaryUsedPercent), [22])
        var edited = work
        edited.authSource = .customDirectory(path: "/fixture/other-work")
        XCTAssertTrue(engine.updateProfile(edited, verifiedSnapshot: snapshot(edited, 31)))
        await probe.release()
        await batch.value
        engine.stop()
        for current in [engine, open(root), open(root)] {
            XCTAssertEqual(current.history[sibling.id]?.map(\.primaryUsedPercent), [22, 65])
            XCTAssertEqual(current.snapshots[sibling.id]?.primaryWindow?.usedPercent, 65)
            XCTAssertEqual(current.history[edited.id]?.map(\.primaryUsedPercent), [31])
        }
    }

    func testCorruptionAfterOpeningRejectsReplacementWithoutRewritingOtherFiles() async throws {
        for path in ["snapshot_cache.json", "history_48h.json"] {
            let (root, engine, bound) = try await siblingFixture()
            try Data("[".utf8).write(to: root.appendingPathComponent(path))
            let before = try files(root)
            var changed = bound
            changed.authSource = .customDirectory(path: "/fixture/replaced")
            XCTAssertFalse(engine.updateProfile(changed, verifiedSnapshot: snapshot(changed, 18)))
            XCTAssertNotNil(engine.persistenceError)
            engine.stop()
            XCTAssertEqual(try files(root), before)
        }
    }
}

extension ProfileConflictTests {
    private func populated(_ profiles: [AccountProfile]) throws -> URL {
        let root = try fixture(profiles)
        let store = UsageHistoryStore(baseDirectory: root)
        var cached = [UUID: UsageSnapshot]()
        var trends = [UUID: [UsageSample]]()
        for (index, row) in profiles.enumerated() {
            let value: Double = index == 0 ? 11 : 73
            cached[row.id] = snapshot(row, value, age: 7200)
            trends[row.id] = samples([value], for: row, age: 7200)
        }
        XCTAssertTrue(store.saveCachedSnapshots(cached))
        XCTAssertTrue(store.saveHistory(trends))
        return root
    }

    private func waitForPendingProbe(_ probe: DelayedProbe) async {
        let end = ContinuousClock.now + .seconds(2)
        while ContinuousClock.now < end {
            if await probe.waiting { return }
            await Task.yield()
        }
        XCTFail("The controlled probe did not start")
    }

    // PRD-23. Work and Personal share a row UUID, but never a folder.
    func testPollStopAndExpiryCannotOverwriteReplacementEvenAfterRejectedEdit() async throws {
        for rejected in [false, true] {
            for held in [false, true] {
                let root = try populated([work])
                let probe = DelayedProbe(blocked: held ? work.id : UUID())
                let stale = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                                               historyStore: UsageHistoryStore(baseDirectory: root),
                                               probes: [.codex: probe], deleteToken: { _ in false })
                let pending = held ? Task { await stale.refreshAll() } : nil
                if held { await waitForPendingProbe(probe) }
                let latest = open(root)
                var personal = work
                personal.label = "Personal"
                personal.authSource = .customDirectory(path: "/fixture/personal")
                XCTAssertTrue(latest.updateProfile(personal, verifiedSnapshot: snapshot(personal, 73, age: 1800)))
                XCTAssertTrue(latest.updateProfile(personal, verifiedSnapshot: snapshot(personal, 91)))
                latest.stop()
                let before = try files(root)
                if rejected {
                    var third = work
                    third.authSource = .customDirectory(path: "/fixture/third")
                    XCTAssertFalse(stale.updateProfile(third, verifiedSnapshot: snapshot(third, 32)))
                }
                if let pending {
                    await probe.release()
                    await pending.value
                } else {
                    await stale.refreshAll()
                }
                XCTAssertEqual(try files(root), before, "A stale poll must not rewrite any file")
                XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
                stale.expireHistory(now: Date().addingTimeInterval(172_801))
                stale.stop()
                XCTAssertEqual(try files(root), before, "Expiry and shutdown must honor the same conflict")
                for _ in 0..<2 {
                    let current = open(root)
                    XCTAssertEqual(current.menuBarSummary.label, "9%")
                    XCTAssertEqual(current.history[personal.id]?.map(\.primaryUsedPercent), [73, 91])
                    current.stop()
                }
            }
        }
    }

    // REL-22. A late poll of a third account must preserve both points from a
    // sibling's completed refresh, with or without simultaneous metadata edits.
    func testHeldPollMergesConcurrentSiblingResultWithAndWithoutMetadataEdits() async throws {
        for rename in [false, true] {
            var sibling = other
            sibling.isEnabled = !rename
            let third = AccountProfile(provider: .codex, label: "Held", authSource: .customDirectory(path: "/fixture/held"),
                                       sortOrder: 2)
            let root = try populated([work, sibling, third])
            let probe = DelayedProbe(blocked: third.id)
            let stale = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                                           historyStore: UsageHistoryStore(baseDirectory: root),
                                           probes: [.codex: probe], deleteToken: { _ in false })
            let request = Task { await stale.refreshAccount(third) }
            await waitForPendingProbe(probe)
            let latest = open(root)
            if rename {
                sibling.label = "Repaired sibling"
                sibling.isEnabled = true
            }
            XCTAssertTrue(latest.updateProfile(sibling, verifiedSnapshot: snapshot(sibling, 19)))
            if rename {
                sibling.isEnabled = false
                XCTAssertTrue(latest.updateProfile(sibling))
                var edited = work
                edited.authSource = .customDirectory(path: "/fixture/new")
                XCTAssertFalse(stale.updateProfile(edited, verifiedSnapshot: snapshot(edited, 17)))
            }
            latest.stop()
            await probe.release()
            await request.value
            stale.stop()
            for _ in 0..<2 {
                let reopened = open(root)
                XCTAssertEqual(reopened.profiles[1], sibling)
                XCTAssertEqual(reopened.history[sibling.id]?.map(\.primaryUsedPercent), [73, 19])
                XCTAssertEqual(reopened.snapshots[sibling.id]?.primaryWindow?.usedPercent, 19)
                XCTAssertEqual(reopened.history[third.id]?.map(\.primaryUsedPercent), [73, 65])
                reopened.stop()
            }
        }
    }

    func testExpiryDoesNotPruneFreshSiblingSavedByAnotherEngine() async throws {
        var sibling = other
        sibling.isEnabled = true
        let root = try populated([work, sibling])
        let stale = open(root)
        let latest = open(root)
        XCTAssertTrue(latest.updateProfile(sibling, verifiedSnapshot: snapshot(sibling, 19)))
        latest.stop()
        stale.expireHistory(now: Date().addingTimeInterval(47 * 3600))
        stale.stop()
        let current = open(root)
        XCTAssertEqual(current.history[sibling.id]?.map(\.primaryUsedPercent), [19])
        XCTAssertNil(current.history[work.id])
    }
}

extension ProfileConflictTests {
    func testStopCannotFlushAnUnfinishedBatchAfterAnotherEngineReplacesSource() async throws {
        var sibling = other
        sibling.isEnabled = true
        let root = try populated([work, sibling])
        let probe = DelayedProbe(blocked: sibling.id)
        let stale = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                                       historyStore: UsageHistoryStore(baseDirectory: root),
                                       probes: [.codex: probe], deleteToken: { _ in false })
        let batch = Task { await stale.refreshAll() }
        await waitForPendingProbe(probe)
        let end = ContinuousClock.now + .seconds(2)
        while stale.snapshots[work.id]?.primaryWindow?.usedPercent != 65, ContinuousClock.now < end {
            await Task.yield()
        }
        XCTAssertEqual(stale.snapshots[work.id]?.primaryWindow?.usedPercent, 65)
        XCTAssertTrue(stale.isRefreshing)
        let latest = open(root)
        var personal = work
        personal.authSource = .customDirectory(path: "/fixture/personal")
        XCTAssertTrue(latest.updateProfile(personal, verifiedSnapshot: snapshot(personal, 91)))
        latest.stop()
        let before = try files(root)
        stale.stop()
        await probe.release()
        await batch.value
        XCTAssertEqual(try files(root), before)
        XCTAssertTrue(stale.persistenceError?.contains("reopen ShadowTracker") == true)
        for _ in 0..<2 {
            let reopened = open(root)
            XCTAssertEqual(reopened.snapshots[work.id]?.primaryWindow?.usedPercent, 91)
            XCTAssertEqual(reopened.history[work.id]?.map(\.primaryUsedPercent), [91])
            XCTAssertEqual(reopened.history[sibling.id]?.map(\.primaryUsedPercent), [73])
            reopened.stop()
        }
    }
}

extension ProfileConflictTests {
    // CX21. A reconnect reloads the cache while a different account's
    // status-line export is in flight. Its capture time, not its arrival,
    // determines which observation wins.
    func testDelayedExportAcrossSiblingReconnectUsesLatestCaptureThroughTwoRestarts() async throws {
        for mode in [MenuBarStyle.iconAndPinned, .iconAndLowest] {
            for newer in [false, true] {
                let first = AccountProfile(provider: .claude, label: "Work", authSource: .customDirectory(path: "/fixture/a"))
                let second = AccountProfile(provider: .claude, label: "Other", authSource: .customDirectory(path: "/fixture/b"),
                                            isPinnedToMenuBar: true, sortOrder: 1)
                let root = try fixture([first, second])
                let disk = UsageHistoryStore(baseDirectory: root)
                XCTAssertTrue(disk.saveCachedSnapshots([:]))
                let epoch = Int(Date().timeIntervalSince1970)
                func export(_ value: Int, age: Int) throws -> UsageSnapshot {
                    let json: [String: Any] = ["captured_at": epoch - age, "rate_limits": [
                        "five_hour": ["used_percentage": value, "resets_at": epoch + 9000]
                    ]]
                    return try XCTUnwrap(ClaudeProbe.parseStatusLine(data: JSONSerialization.data(withJSONObject: json),
                                                                    accountID: second.id))
                }
                let seed = open(root)
                seed.settings.menuBarStyle = mode
                XCTAssertTrue(seed.updateProfile(second, verifiedSnapshot: try export(14, age: 1950)))
                seed.stop()
                let held = try export(newer ? 92 : 24, age: newer ? 10 : 1400)
                let probe = DelayedProbe(blocked: second.id, reading: held)
                let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root), historyStore: disk,
                                                probes: [.claude: probe], deleteToken: { _ in false })
                let request = Task { await engine.refreshAccount(second) }
                await waitForPendingProbe(probe)
                let latest = open(root)
                XCTAssertTrue(latest.updateProfile(second, verifiedSnapshot: try export(74, age: 60)))
                latest.stop()
                var changed = first
                changed.authSource = .customDirectory(path: "/fixture/c")
                XCTAssertTrue(engine.updateProfile(changed, verifiedSnapshot: snapshot(changed, 42, age: 50)))
                XCTAssertEqual(engine.menuBarSummary.label, "26%")
                await probe.release()
                await request.value
                engine.stop()
                let expected: Double = newer ? 92 : 74
                XCTAssertEqual(try disk.readCachedSnapshots()[second.id]?.currentWindow()?.usedPercent, expected)
                XCTAssertEqual(try disk.readHistory()[second.id]?.last?.primaryUsedPercent, expected)
                for current in [engine, open(root), open(root)] {
                    XCTAssertEqual(current.menuBarSummary.label, newer ? "8%" : "26%")
                    XCTAssertEqual(current.snapshots[second.id]?.currentWindow()?.usedPercent, expected)
                    XCTAssertEqual(current.history[second.id]?.last?.primaryUsedPercent, expected)
                    current.stop()
                }
            }
        }
    }

    // REL-23. Observation times can differ by less than the precision of the
    // ISO timestamp. Completion, cancellation and pruning must all agree.
    func testSubsecondObservationsMergeByCaptureTimeAndPreferDiskOnTies() async throws {
        enum Finish { case complete, stop, expire }
        for finish in [Finish.complete, .stop, .expire] {
            for (pending, saved) in [(0.1, 0.9), (0.1, 0.1), (0.9, 0.1)] {
                var sibling = other
                sibling.isEnabled = true
                let root = try populated([work, sibling])
                let disk = UsageHistoryStore(baseDirectory: root)
                let second = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 10)
                var local = snapshot(work, 27)
                local.fetchedAt = second.addingTimeInterval(pending)
                var durable = snapshot(work, 19)
                durable.fetchedAt = second.addingTimeInterval(saved)
                let probe = DelayedProbe(blocked: sibling.id, reading: local)
                let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root), historyStore: disk,
                                                probes: [.codex: probe], deleteToken: { _ in false })
                let batch = Task { await engine.refreshAll() }
                await waitForPendingProbe(probe)
                let end = ContinuousClock.now + .seconds(2)
                while engine.snapshots[work.id]?.fetchedAt != local.fetchedAt, ContinuousClock.now < end {
                    await Task.yield()
                }
                XCTAssertEqual(engine.snapshots[work.id]?.fetchedAt, local.fetchedAt)
                let latest = open(root)
                XCTAssertTrue(latest.updateProfile(work, verifiedSnapshot: durable))
                latest.stop()
                XCTAssertEqual(try disk.readCachedSnapshots()[work.id]?.fetchedAt, durable.fetchedAt)
                XCTAssertEqual(try disk.readHistory()[work.id]?.last?.timestamp, durable.fetchedAt)
                let expected = pending > saved ? local : durable
                switch finish {
                case .complete: break
                case .stop: engine.stop()
                case .expire:
                    engine.expireHistory(now: Date().addingTimeInterval(47 * 3600))
                    XCTAssertEqual(try disk.readHistory()[work.id]?.last?.primaryUsedPercent, expected.primaryWindow?.usedPercent)
                }
                await probe.release()
                await batch.value
                engine.stop()
                for current in [engine, open(root), open(root)] {
                    let observation = current.snapshots[work.id]
                    let point = current.history[work.id]?.last
                    XCTAssertEqual(observation?.fetchedAt, expected.fetchedAt)
                    XCTAssertEqual(observation?.primaryWindow?.usedPercent, expected.primaryWindow?.usedPercent)
                    XCTAssertEqual(point?.timestamp, expected.fetchedAt)
                    XCTAssertEqual(point?.primaryUsedPercent, expected.primaryWindow?.usedPercent)
                    current.stop()
                }
            }
        }
    }
}

extension ProfileConflictTests {
    func testWholeSecondExportTieKeepsCommittedHeadlineAndTrendTogether() async throws {
        let captured = Int(Date().timeIntervalSince1970) - 60
        for mode in [MenuBarStyle.iconAndPinned, .iconAndLowest] {
            for delta in [-1, 0, 1] {
                let row = AccountProfile(provider: .claude, label: "Work", isPinnedToMenuBar: true)
                let root = try fixture([row])
                XCTAssertTrue(UsageHistoryStore(baseDirectory: root).saveCachedSnapshots([:]))
                func export(_ percent: Int, at timestamp: Int) throws -> UsageSnapshot {
                    let payload: [String: Any] = ["captured_at": timestamp, "rate_limits": [
                        "five_hour": ["used_percentage": percent, "resets_at": captured + 9000]
                    ]]
                    return try XCTUnwrap(ClaudeProbe.parseStatusLine(data: JSONSerialization.data(withJSONObject: payload),
                                                                    accountID: row.id))
                }
                let first = open(root)
                first.settings.menuBarStyle = mode
                XCTAssertTrue(first.updateProfile(row, verifiedSnapshot: try export(91, at: captured)))
                first.stop()
                let next = try export(11, at: captured + delta)
                let probe = DelayedProbe(blocked: UUID(), reading: next)
                let engine = UsageMonitorEngine(profileStore: ProfileStore(baseDirectory: root),
                                                historyStore: UsageHistoryStore(baseDirectory: root),
                                                probes: [.claude: probe], deleteToken: { _ in false })
                await engine.refreshAll()
                engine.stop()
                let expected: Double = delta > 0 ? 11 : 91
                for current in [engine, open(root), open(root)] {
                    XCTAssertEqual(current.menuBarSummary.label, delta > 0 ? "89%" : "9%")
                    XCTAssertEqual(current.snapshots[row.id]?.primaryWindow?.usedPercent, expected)
                    XCTAssertEqual(current.history[row.id]?.last?.primaryUsedPercent, expected)
                    current.stop()
                }
            }
        }
    }
}
