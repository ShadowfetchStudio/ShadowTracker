import ShadowTrackerCore
import SwiftUI

enum ProviderTheme {
    static func accentColor(for provider: ProviderKind) -> Color {
        switch provider {
        case .codex:
            return Color(nsColor: .systemTeal)
        case .claude:
            return Color(nsColor: .systemOrange)
        case .antigravity:
            return Color(nsColor: .systemBlue)
        case .grok:
            return Color(nsColor: .systemIndigo)
        case .muse:
            return Color(nsColor: .systemPurple)
        }
    }

    static func paceColor(for zone: PaceZone) -> Color {
        switch zone {
        case .healthy:
            return Color(nsColor: .systemGreen)
        case .warning:
            return Color(nsColor: .systemOrange)
        case .critical:
            return Color(nsColor: .systemRed)
        }
    }
}
