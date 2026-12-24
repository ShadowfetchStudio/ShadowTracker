import ShadowTrackerCore
import SwiftUI

/// Translucent Control Center-style card representing one individual AI account.
struct AccountCardView: View {
    let profile: AccountProfile
    let snapshot: UsageSnapshot?
    let samples: [UsageSample]
    let percentageMode: DisplayPercentageMode
    let showSparkline: Bool
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onRefresh: () -> Void
    let onSignIn: () -> Void
    let onTogglePin: () -> Void
    let onEdit: () -> Void

    @State private var isHovering = false

    private var accent: Color {
        ProviderTheme.accentColor(for: profile.provider)
    }

    private var worstZone: PaceZone {
        guard let snapshot, snapshot.state.isUsable else { return .healthy }
        return PaceCalculator.worstZone(for: snapshot)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Card Header
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(accent.opacity(0.14))
                        .frame(width: 26, height: 26)
                    Image(systemName: profile.provider.symbolName)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(accent)
                }

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(profile.label)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if profile.isPinnedToMenuBar {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 8.5))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let sub = subtitleText {
                        Text(sub)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                if let plan = snapshot?.planName, !plan.isEmpty {
                    Text(plan)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6.5)
                        .padding(.vertical, 2)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.primary.opacity(0.065))
                        )
                }

                Circle()
                    .fill(statusDotColor)
                    .frame(width: 7, height: 7)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onToggleExpand()
            }

            // Quota Windows or Status Message
            if let snapshot {
                if !snapshot.windows.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(snapshot.windows) { window in
                            PaceBarView(
                                window: window,
                                percentageMode: percentageMode,
                                now: Date()
                            )
                        }
                    }
                }

                if let message = snapshot.state.statusMessage {
                    HStack(spacing: 6) {
                        Image(systemName: snapshot.state.isUsable ? "info.circle" : "exclamationmark.triangle.fill")
                            .font(.system(size: 10.5))
                            .foregroundStyle(snapshot.state.isUsable ? Color.secondary : Color.orange)
                        Text(message)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if !snapshot.state.isUsable {
                            Spacer(minLength: 4)
                            Button("Sign In") {
                                onSignIn()
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.mini)
                        }
                    }
                    .padding(.top, snapshot.windows.isEmpty ? 0 : 2)
                }
            } else {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("Checking usage…")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            // Expandable Details (Sparkline, Credits, Source, Quick Actions)
            if isExpanded {
                Divider()
                    .opacity(0.5)

                VStack(alignment: .leading, spacing: 8) {
                    if showSparkline, let snapshot, snapshot.state.isUsable {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("48-Hour Trend")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.tertiary)
                            SparklineView(
                                samples: samples,
                                tint: ProviderTheme.paceColor(for: worstZone)
                            )
                        }
                    }

                    if let credits = snapshot?.credits {
                        creditsRow(credits)
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.tertiary)
                        Text(profile.authSource.summary)
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        if let fetchedAt = snapshot?.fetchedAt {
                            Text(PaceCalculator.formatRelativeAge(since: fetchedAt))
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                        }
                    }

                    HStack(spacing: 6) {
                        actionButton(title: "Refresh", icon: "arrow.clockwise", action: onRefresh)
                        actionButton(title: "Sign In", icon: "person.badge.key", action: onSignIn)
                        actionButton(
                            title: profile.isPinnedToMenuBar ? "Unpin" : "Pin",
                            icon: profile.isPinnedToMenuBar ? "pin.slash" : "pin",
                            action: onTogglePin
                        )
                        Spacer()
                        actionButton(title: "Edit", icon: "slider.horizontal.3", action: onEdit)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(isHovering ? 0.065 : 0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(borderColor, lineWidth: worstZone == .critical ? 1 : 0.5)
        )
        .onHover { hovering in
            isHovering = hovering
        }
    }

    private var subtitleText: String? {
        if let email = snapshot?.accountEmail, !email.isEmpty {
            return email
        }
        if let id = profile.accountIdentifier, !id.isEmpty {
            return id
        }
        return profile.provider.subtitle
    }

    private var statusDotColor: Color {
        guard let snapshot else { return Color.secondary.opacity(0.4) }
        switch snapshot.state {
        case .ok:
            if snapshot.isStale() { return Color(nsColor: .systemYellow) }
            return ProviderTheme.paceColor(for: worstZone)
        case .localOnly:
            return Color(nsColor: .systemBlue)
        case .authRequired:
            return Color(nsColor: .systemOrange)
        case .error:
            return Color(nsColor: .systemRed)
        }
    }

    private var borderColor: Color {
        if worstZone == .critical {
            return Color(nsColor: .systemRed).opacity(0.45)
        }
        return Color.primary.opacity(0.085)
    }

    @ViewBuilder
    private func creditsRow(_ credits: CreditsInfo) -> some View {
        HStack(spacing: 8) {
            if let remaining = credits.remainingUSD {
                Label(String(format: "$%.2f left", remaining), systemImage: "creditcard")
                    .font(.system(size: 10.5, weight: .medium, design: .rounded).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if let resets = credits.bankedResets, resets > 0 {
                Label("\(resets) banked reset\(resets == 1 ? "" : "s")", systemImage: "sparkles")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            if let note = credits.note, !note.isEmpty {
                Text(note)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func actionButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 10.5, weight: .medium))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
        }
        .buttonStyle(.plain)
    }
}
