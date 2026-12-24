import ShadowTrackerCore
import SwiftUI

/// Minimal Apple-style 48-hour usage trend sparkline.
struct SparklineView: View {
    let samples: [UsageSample]
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1)
            let h = max(geo.size.height, 1)

            if samples.count >= 2 {
                let points = normalizedPoints(width: w, height: h)

                ZStack {
                    // Soft vertical gradient fill
                    Path { path in
                        guard let first = points.first, let last = points.last else { return }
                        path.move(to: CGPoint(x: first.x, y: h))
                        for pt in points {
                            path.addLine(to: pt)
                        }
                        path.addLine(to: CGPoint(x: last.x, y: h))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.22), tint.opacity(0.01)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Crisp stroke
                    Path { path in
                        guard let first = points.first else { return }
                        path.move(to: first)
                        for pt in points.dropFirst() {
                            path.addLine(to: pt)
                        }
                    }
                    .stroke(tint, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

                    // Latest point dot
                    if let last = points.last {
                        Circle()
                            .fill(tint)
                            .frame(width: 4.5, height: 4.5)
                            .position(last)
                    }
                }
            } else {
                HStack {
                    Text("Collecting 48h trend…")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(height: 26)
    }

    private func normalizedPoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        let count = samples.count
        let stepX = width / CGFloat(max(count - 1, 1))
        let topPad: CGFloat = 3
        let bottomPad: CGFloat = 3
        let usableH = max(height - topPad - bottomPad, 1)

        return samples.enumerated().map { index, sample in
            let x = CGFloat(index) * stepX
            let normalizedY = min(max(sample.primaryUsedPercent / 100.0, 0), 1)
            let y = topPad + (1.0 - CGFloat(normalizedY)) * usableH
            return CGPoint(x: x, y: y)
        }
    }
}
