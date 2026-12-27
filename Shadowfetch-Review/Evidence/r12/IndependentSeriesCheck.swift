import Foundation
import XCTest
@testable import ShadowTrackerCore

@MainActor final class IndependentSeriesCheck: XCTestCase {
    private func root() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        addTeardownBlock {try FileManager.default.removeItem(at:dir)}
        return dir
    }
    func testMixedWindowAcrossResetBeforeFirstRead() async throws {
        let dir=try root(), id=UUID()
        let p = AccountProfile(id:id,provider:.claude,label:"Local",authSource:.customDirectory(path:dir.path))
        try ProfileStore(baseDirectory:dir).saveProfiles([p])
        let t=Int(Date().timeIntervalSince1970)
        let body:[String:Any]=["captured_at":t-120,"rate_limits":[
             "five_hour":["used_percentage":80,"resets_at":t-60],
             "seven_day":["used_percentage":32,"resets_at":t+3600]]]
        try JSONSerialization.data(withJSONObject:body).write(to:dir.appendingPathComponent(ClaudeProbe.usageFileName))
        func open() -> UsageMonitorEngine {
            UsageMonitorEngine(profileStore:ProfileStore(baseDirectory:dir),historyStore:UsageHistoryStore(baseDirectory:dir),probes:[.claude:ClaudeProbe()],deleteToken:{_ in fatalError()})
        }
        let fresh=open();await fresh.refreshAll();fresh.stop()
        XCTAssertEqual(fresh.menuBarSummary.label,"68%")
        XCTAssertEqual(fresh.history[id]?.last?.primaryUsedPercent,32)
        let second=open()
        XCTAssertEqual(second.menuBarSummary.label,"68%","Relaunch")
        await second.refreshAll()
        XCTAssertEqual(second.menuBarSummary.label,"68%","Poll same export")
    }
    struct Reply:ProviderProbe {
        let kind = ProviderKind.antigravity
        let email:String
        let used:Double
        let capture:Date
        func fetchUsage(for profile:AccountProfile) async -> UsageSnapshot {
            var item=UsageSnapshot(accountID:profile.id,provider:kind,accountEmail:email,windows:[QuotaWindow(id:"D",title:"Day",usedPercent:used)],fetchedAt:capture)
            item.accountSelector = "Org"
            return item
        }
    }
    func testLegacyOwnerAfterRepeatedOutages() async throws {
        for mismatch in [true,false] {
            for stop in [true,false] {
                let dir=try root(),store=ProfileStore(baseDirectory:dir),history=UsageHistoryStore(baseDirectory:dir),id=UUID()
                let path=dir.appendingPathComponent("snapshot_cache.json")
                let row=AccountProfile(id:id,provider:.antigravity,label:"Work",accountIdentifier:"Org",authSource:.multiAccountFile(path:"/fixture/cockpit",accountKey:"Org"))
                try store.saveProfiles([row])
                let now = Date(timeIntervalSince1970:floor((Date().timeIntervalSince1970-10)/1200)*1200)
                let work="work@example.test", personal="personal@example.test"
                var first=Reply(email:work,used:11,capture:now.addingTimeInterval(-2401))
                var reading=await first.fetchUsage(for:row)
                reading.sourceFingerprint=row.authSource.readingFingerprint
                XCTAssertTrue(history.saveCachedSnapshots([id:reading]))
                var point=UsageSample(timestamp:reading.fetchedAt,primaryUsedPercent:11,paceZone:.healthy)
                point.seriesSource=row.authSource.readingFingerprint;point.seriesIdentity=row.readingIdentity
                XCTAssertTrue(history.saveHistory([id:[point]]))
                func open(_ email:String, _ percent:Double, _ offset:Double) -> UsageMonitorEngine {
                    UsageMonitorEngine(profileStore:store,historyStore:history,probes:[.antigravity:Reply(email:email,used:percent,capture:now.addingTimeInterval(offset))],deleteToken:{_ in fatalError()})
                }
                let attempt=open(mismatch ? personal:work,32,-6)
                await attempt.refreshAll();attempt.stop()
                let accepted:[Double]=mismatch ? [11] : [11,32]
                XCTAssertEqual(try history.readHistory()[id]?.map(\.primaryUsedPercent),accepted)
                XCTAssertEqual(try store.readProfiles().first?.accountIdentifier,work)
                for _ in 0..<2 {
                    let next=open(personal,46,-5)
                    XCTAssertEqual(next.history[id]?.map(\.primaryUsedPercent),accepted)
                    await next.refreshAll();next.stop()
                    XCTAssertEqual(next.history[id]?.map(\.primaryUsedPercent),accepted)
                }
                for (percent, offset) in [(53.0,-4.0),(92.0,4.0)] {
                    try Data("x".utf8).write(to:path)
                    let next=open(work,percent,offset)
                    await next.refreshAll()
                    if stop {next.stop()}
                    try FileManager.default.removeItem(at:path)
                    if !stop {next.retryCleanup();next.stop()}
                    let expected:[Double]=percent==53 ? [11,53] : [11,53,92]
                    for _ in 0..<2 {
                        let reopened=open(work,0,0)
                        XCTAssertEqual(reopened.history[id]?.map(\.primaryUsedPercent),expected)
                        XCTAssertEqual(try history.readHistory()[id]?.map(\.primaryUsedPercent),expected)
                        reopened.stop()
                    }
                    if !FileManager.default.fileExists(atPath:path.path) { XCTAssertTrue(history.saveCachedSnapshots([:])) }
                }
            }
        }
    }
}
