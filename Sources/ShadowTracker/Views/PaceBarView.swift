import ShadowTrackerCore
import SwiftUI

/// Control Center-inspired quota bar with an even-pace reference tick and monospaced countdown.
struct PaceBarView: View {
    let window: QuotaWindow
    let percentageMode: DisplayPercentageMode
    let now: Date

    private var assessment: PaceAssessment {
        PaceCalculator.assess(window: window, now: now)
    }

    private var barColor: Color {
        ProviderTheme.paceColor(for: assessment.zone)
    }

    private var primaryPercentText: String {
        switch percentageMode {
        case .remaining:
            return "\(Int(round(window.remainingPercent)))% left"
        case .used:
            return "\(Int(round(window.usedPercent)))% used"
        }
    }

    private var resetText: String? {
        PaceCalculator.formatResetCountdown(to: window.resetsAt, now: now)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(window.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if let detail = window.detail, !detail.isEmpty {
                    Text("· \(detail)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if let resetText {
                    HStack(spacing: 2.5) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 8.5, weight: .semibold))
                        Text(resetText)
                    }
                    .font(.system(size: 10.5, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(resetColor)
                }

                Text(primaryPercentText)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(assessment.zone == .healthy ? Color.primary : barColor)
                    .frame(minWidth: 52, alignment: .trailing)
            }

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let fillFraction = min(max(window.usedPercent / 100.0, 0), 1)

                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.primary.opacity(0.09))

                    Capsule(style: .continuous)
                        .fill(barColor.gradient)
                        .frame(width: max(fillFraction > 0 ? 4 : 0, width * fillFraction))

                    // Delicate vertical even-pace marker
                    if let expected = assessment.expectedUsedPercent, expected > 2, expected < 98 {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color.primary.opacity(0.55))
                            .frame(width: 1.5, height: 10)
                            .offset(x: width * (expected / 100.0) - 0.75)
                            .help("Even pace target: \(Int(round(expected)))% used")
                    }
                }
            }
            .frame(height: 6)
        }
    }

    private var resetColor: Color {
        guard let resetsAt = window.resetsAt else { return .secondary }
        let remaining = resetsAt.timeIntervalSince(now)
        if remaining < 3600 { return Color(nsColor: .systemRed) }
        if remaining < 6 * 3600 { return Color(nsColor: .systemOrange) }
        return .secondary
    }
}
