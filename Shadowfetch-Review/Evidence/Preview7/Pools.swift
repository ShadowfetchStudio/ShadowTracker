import Foundation
import ShadowTrackerCore

let now = Date(timeIntervalSince1970: 1704067200)
let id = UUID()
let dates = Int(CommandLine.arguments[1])!
let models = Dictionary(uniqueKeysWithValues: (0..<48).map { i in
    let model = (i.isMultiple(of: 2) ? "gemini-" : "claude-") + String(i)
    let reset = String(format: "2024-01-01T01:00:%02dZ", i % dates)
    let quota: [String: Any] = ["remainingFraction": i < 2 ? 0.25 : 0.75, "resetTime": reset]
    return (model, ["quotaInfo": quota])
})
let data = try JSONSerialization.data(withJSONObject: ["models": models], options: .sortedKeys)
func run(_ count: Int) {
    for _ in 0..<count {
        let snapshot = AntigravityProbe.parseFetchAvailableModelsResponse(data: data, accountID: id, now: now)!
        precondition(snapshot.windows.map(\.usedPercent) == [75, 75])
        precondition(snapshot.windows.map(\.resetsAt) == [now.addingTimeInterval(3600), now.addingTimeInterval(3601)])
    }
}
run(5)
let start = DispatchTime.now().uptimeNanoseconds
run(100)
print(Double(DispatchTime.now().uptimeNanoseconds - start)/1e8)
