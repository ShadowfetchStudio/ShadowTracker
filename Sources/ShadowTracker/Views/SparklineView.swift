import ShadowTrackerCore
import SwiftUI

/// A fixed 48-hour scale. Blanks represent intervals without a reading.
struct SparklineView: View {
    let samples: [UsageSample]
    let tint: Color
    let now: Date

    var body: some View {
        Canvas { context, size in
            for segment in samples.contiguousReadings {
                var line = Path()
                for (index, sample) in segment.enumerated() {
                    let x = 2 + sample.positionInHistory(now: now) * max(0, size.width - 4)
                    let y = 3 + (1 - min(1, max(0, sample.primaryUsedPercent / 100))) * max(0, size.height - 6)
                    let point = CGPoint(x: x, y: y)
                    if index == 0 { line.move(to: point) } else { line.addLine(to: point) }
                    if index == segment.count - 1 {
                        context.fill(Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)), with: .color(tint))
                    }
                }
                context.stroke(line, with: .color(tint), lineWidth: 1.5)
            }
        }
        .frame(height: 30)
    }
}
