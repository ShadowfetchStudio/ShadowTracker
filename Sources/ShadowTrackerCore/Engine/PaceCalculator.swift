import Foundation

public struct PaceAssessment: Equatable, Sendable {
    /// Expected even-pace percentage used at `now` in [0, 100], if window duration & reset time are known.
    public let expectedUsedPercent: Double?
    /// `usedPercent - expectedUsedPercent` (positive means burning faster than even pace).
    public let deltaPercent: Double?
    public let zone: PaceZone

    public init(expectedUsedPercent: Double?, deltaPercent: Double?, zone: PaceZone) {
        self.expectedUsedPercent = expectedUsedPercent
        self.deltaPercent = deltaPercent
        self.zone = zone
    }
}

/// Computes even-pace usage markers, health zones, and human-friendly reset countdowns.
public enum PaceCalculator {
    public static func assess(window: QuotaWindow, now: Date = Date()) -> PaceAssessment {
        let used = window.usedPercent

        if let duration = window.windowDurationSeconds, duration > 0, let resetsAt = window.resetsAt {
            let remaining = resetsAt.timeIntervalSince(now)
            let elapsed = duration - remaining
            let fraction = min(max(elapsed / duration, 0), 1)
            let expected = fraction * 100.0
            let delta = used - expected

            let zone: PaceZone
            if used >= 90 || delta > 12 {
                zone = .critical
            } else if used >= 75 || delta > 3 {
                zone = .warning
            } else {
                zone = .healthy
            }
            return PaceAssessment(expectedUsedPercent: expected, deltaPercent: delta, zone: zone)
        }

        // Fallback when reset time or window duration is unknown.
        let zone: PaceZone
        if used >= 88 {
            zone = .critical
        } else if used >= 70 {
            zone = .warning
        } else {
            zone = .healthy
        }
        return PaceAssessment(expectedUsedPercent: nil, deltaPercent: nil, zone: zone)
    }

    public static func worstZone(for snapshot: UsageSnapshot, now: Date = Date()) -> PaceZone {
        snapshot.windows
            .map { assess(window: $0, now: now).zone }
            .max() ?? .healthy
    }

    public static func formatResetCountdown(to resetsAt: Date?, now: Date = Date()) -> String? {
        guard let resetsAt else { return nil }
        let interval = resetsAt.timeIntervalSince(now)
        guard interval.isFinite, abs(interval) < Double(Int.max) else { return nil }
        let seconds = Int(interval.rounded(.up))
        if seconds <= 0 {
            return "Awaiting update"
        }
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if seconds < 60 { return "<1m" }

        if days > 0 {
            return "\(days)d \(hours)h"
        } else if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(max(1, minutes))m"
        }
    }

    public static func formatRelativeAge(since date: Date, now: Date = Date()) -> String {
        let elapsed = now.timeIntervalSince(date)
        if elapsed < -60 { return "Check your clock" }
        guard elapsed.isFinite, elapsed < Double(Int.max) else { return "Unknown time" }
        let seconds = max(0, Int(elapsed))
        if seconds < 10 { return "Just now" }
        if seconds < 60 { return "\(seconds)s ago" }
        let minutes = seconds / 60
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        return "\(hours)h ago"
    }
}
