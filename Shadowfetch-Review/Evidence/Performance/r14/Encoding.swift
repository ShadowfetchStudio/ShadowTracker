import Foundation
import ShadowTrackerCore

@main
struct EncodeHistory {
    static func main() throws {
        let args = CommandLine.arguments
        let input = try Data(contentsOf: URL(fileURLWithPath: args[1]))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let histories = try decoder.decode([String: [UsageSample]].self, from: input)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let iterations = Int(args[3])!
        var output = try encoder.encode(histories)
        if iterations > 0 {
            for _ in 0..<2 { output = try encoder.encode(histories) }
            var captured: [Data] = []
            captured.reserveCapacity(iterations)
            for _ in 0..<iterations {
                let start = DispatchTime.now().uptimeNanoseconds
                let data = try encoder.encode(histories)
                let elapsed = DispatchTime.now().uptimeNanoseconds - start
                precondition(data.count == output.count)
                captured.append(data)
                print(elapsed)
                output = data
            }
            for data in captured {
                let roundTrip = try decoder.decode([String: [UsageSample]].self, from: data)
                precondition(roundTrip == histories)
            }
        }
        let reopened = try decoder.decode([String: [UsageSample]].self, from: output)
        precondition(reopened == histories)
        try output.write(to: URL(fileURLWithPath: args[2]))
    }
}
