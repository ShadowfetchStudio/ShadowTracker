import Foundation
public enum ProviderKind: String, Codable, Sendable { case codex }
struct StoreRevision: Equatable { init?(_ path:URL){} }
@main struct Compare {
  static func main() throws {
     let root = URL(fileURLWithPath:FileManager.default.currentDirectoryPath)
     let old = UsageHistoryStore(baseDirectory:root.appendingPathComponent("old"))
     let new = FastHistoryStore(baseDirectory:root.appendingPathComponent("new"))
     let now = Date(timeIntervalSince1970:floor(Date().timeIntervalSince1970)-1).addingTimeInterval(0.91)
     let series = (1...24).reversed().map { UsageSample(timestamp:now.addingTimeInterval(-1200*Double($0)),primaryUsedPercent:30,paceZone:.healthy) }
     let ids = (0..<48).map { _ in UUID() }
     let tag = Data(repeating:17,count:32)
     var baseline = Dictionary(uniqueKeysWithValues:ids.map { ($0, series) })
     var candidate = baseline.mapValues { $0.map { FastUsageSample(timestamp:$0.timestamp,primaryUsedPercent:$0.primaryUsedPercent,paceZone:$0.paceZone) } }
     for id in ids {
        old.recordSample(accountID:id,usedPercent:42,paceZone:.healthy,now:now,into:&baseline,persist:false,seriesSource:tag,seriesIdentity:tag)
        new.recordSample(accountID:id,usedPercent:42,paceZone:.healthy,now:now,into:&candidate,persist:false,seriesSource:tag,seriesIdentity:tag)
     }
     let encoder = JSONEncoder()
     encoder.dateEncodingStrategy = .iso8601
     let first = Dictionary(uniqueKeysWithValues:baseline.map{($0.key.uuidString,$0.value)})
     let second = Dictionary(uniqueKeysWithValues:candidate.map{($0.key.uuidString,$0.value)})
     precondition(old.saveHistory(baseline) && new.saveHistory(candidate))
     var total = [[Double](),[Double]()]
     for round in 0..<50 {
        for arm in (round % 2 == 0 ? [0,1] : [1,0]) {
           let start = DispatchTime.now().uptimeNanoseconds
           let result = try arm == 0 ? encoder.encode(first) : encoder.encode(second)
           let end = DispatchTime.now().uptimeNanoseconds
           precondition(!result.isEmpty)
           if round >= 10 { total[arm].append(Double(end-start)/1e6) }
        }
     }
     precondition(old.loadHistory().count == new.loadHistory().count)
     let restored = new.loadHistory(); for id in ids { precondition(restored[id]?.last?.timestamp == now) }
     let oldData = try Data(contentsOf:root.appendingPathComponent("old/history_48h.json"))
     let newData = try Data(contentsOf:root.appendingPathComponent("new/history_48h.json"))
     let oldObject = try JSONSerialization.jsonObject(with:oldData) as! NSDictionary
     let newObject = try JSONSerialization.jsonObject(with:newData) as! NSDictionary
     precondition(oldObject == newObject)
     let last = candidate[ids[0]]!.count-1
     for d in [0.0,0.15] {
        let edited=Date(timeIntervalSince1970:floor(now.timeIntervalSince1970)-10+d)
        candidate[ids[0]]![last].timestamp=edited
        precondition(new.saveHistory(candidate))
        let after=new.loadHistory()[ids[0]]![last]
        precondition(after.timestamp==edited && after.observationFraction==nil)
     }
     for i in 0...1 { let sorted=total[i].sorted(); print(i,sorted[20],sorted[36]) }
     print("wins", zip(total[0],total[1]).filter { $0.0>$0.1 }.count,"of",total[0].count)
     print("p50 delta percent",100*(total[1].sorted()[20]/total[0].sorted()[20]-1))
  }
}
