import ShadowTrackerCore
import SwiftUI

struct PaceBarView: View {
    let window: QuotaWindow
    let percentageMode: DisplayPercentageMode
    let now: Date
    let isHistorical: Bool

    var body: some View {
        let value = QuotaPresentation(window: window, mode: percentageMode, now: now)
        let dimmed = isHistorical || value.isExpired
        let color = dimmed ? Color.secondary : ProviderTheme.paceColor(for: value.zone)
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(window.title)
                    .font(.callout.weight(.medium))
                    .lineLimit(2)
                Spacer(minLength: 0)
                if let reset = value.reset {
                    HStack(spacing: 3) {
                        if !value.isExpired {
                            Image(systemName: "clock").imageScale(.small)
                        }
                        Text(reset)
                    }
                    .font(.caption)
                    .foregroundStyle(.primary.opacity(0.86))
                    .help(window.resetsAt?.formatted(date: .abbreviated, time: .shortened) ?? reset)
                    .fixedSize()
                }
                Text(value.label)
                    .font(.body.weight(.semibold))
                    .frame(minWidth: 60, alignment: .trailing)
                    .fixedSize()
            }
            .monospacedDigit()
            GeometryReader { bounds in
                let width = max(0, bounds.size.width)
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.10))
                    Capsule().fill(color)
                        .frame(width: width * value.percent / 100)
                    if let expected = value.expected, !dimmed, (2...98).contains(expected) {
                        Capsule().fill(.primary)
                            .frame(width: 2, height: 10)
                            .background(Capsule().fill(.background).padding(-1))
                            .offset(x: width * expected / 100 - 1)
                            .help("Even pace · \(QuotaPresentation.number(expected)) \(percentageMode == .remaining ? "left" : "used")")
                    }
                }
                .frame(height: 6)
            }
            .frame(height: 6)
            if window.detail?.isEmpty == false || (!dimmed && value.status != nil) {
                HStack(spacing: 5) {
                    if let status = value.status, !dimmed {
                        Image(systemName: value.zone == .critical ? "exclamationmark.triangle.fill" : "gauge.with.dots.needle.67percent")
                            .foregroundStyle(color)
                        Text(status).fontWeight(.medium)
                    }
                    if let detail = window.detail, !detail.isEmpty {
                        Spacer(minLength: 0)
                        Text(detail).foregroundStyle(.primary.opacity(0.86))
                    }
                }
                .font(.caption)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel(window.title)
        .accessibilityValue([dimmed ? "Last reading" : nil, value.label, dimmed ? nil : value.status,
                             dimmed ? nil : value.expected.map { "Even pace \(QuotaPresentation.number($0)) \(percentageMode == .remaining ? "left" : "used")" },
                             window.detail, value.reset.map { value.isExpired ? $0 : "Resets in \($0)" }]
            .compactMap { $0 }.joined(separator: ", "))
    }
}
