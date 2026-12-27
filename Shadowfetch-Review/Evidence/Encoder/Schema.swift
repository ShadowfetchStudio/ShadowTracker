import Foundation
@testable import ShadowTrackerCore
@main struct Schema {
  static func main() throws {
    var list = [UsageSample]()
    let identity = Data(repeating:43,count:32)
    for zone in [PaceZone.healthy,.warning,.critical] {
      for bits in 0..<32 {
        var point = UsageSample(timestamp:Date(timeIntervalSince1970:1_799_999_999),primaryUsedPercent:77.92,paceZone:zone)
        if bits&1==1 { point.observationFraction=0.15625 }
        if bits&2==2 { point.seriesSource=identity }
        if bits&4==4 { point.seriesIdentity=identity }
        if bits&8==8 { point.recoveryOwner = .init(provider:.antigravity,identifier:"user@example.test",selector:"org",sourceFingerprint:identity) }
        if bits&16==16 { point.windowUsage=["5-hour":30.0,"weekly":91.5] }
        list.append(point)
      }
    }
    let encoder = JSONEncoder(), decoder = JSONDecoder()
    encoder.outputFormatting = .sortedKeys
    for raw in [true,false] {
       encoder.dateEncodingStrategy = raw ? .deferredToDate:.iso8601
       decoder.dateDecodingStrategy = raw ? .deferredToDate:.iso8601
       let bytes = try encoder.encode(list)
       let decoded = try decoder.decode([UsageSample].self,from:bytes)
       precondition(decoded==list)
       try bytes.write(to:URL(fileURLWithPath:CommandLine.arguments[1]+"/schema-\(raw).json"))
       print(CommandLine.arguments[1],raw,bytes.count,list.count,"round trips")
    }
  }
}
