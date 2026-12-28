import ShadowTrackerCore
import SwiftUI

/// Both account surfaces need the same one-shot wakeup when a provider wait ends.
struct RetryAvailability<Content: View>: View {
    let deadline: Date?
    let now: Date
    @ViewBuilder let content: (Date?) -> Content
    @State private var elapsedDeadline: Date?

    var body: some View {
        let waiting = deadline.flatMap { $0 > now && $0 != elapsedDeadline ? $0 : nil }
        content(waiting)
            .task(id: deadline) {
                guard let deadline else { return }
                // Re-enable immediately when the view reappears after the deadline.
                // Only a waiting view needs an extra wakeup between dashboard ticks.
                while deadline > Date() {
                    let delay = min(86_400, max(0, deadline.timeIntervalSinceNow))
                    do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                }
                if !Task.isCancelled { elapsedDeadline = deadline }
            }
    }
}

struct AccountCardView: View {
    let row: DashboardAccount
    let samples: [UsageSample]
    let settings: AppSettings
    let now: Date
    let demo: Bool
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onRefresh: () async -> Void
    let onSignIn: () -> Void
    let onTogglePin: () -> Void
    let onEdit: () -> Void

    @State private var refreshing = false
    private var profile: AccountProfile { row.profile }
    private var snapshot: UsageSnapshot? { row.snapshot }
    private var accent: Color { ProviderTheme.accentColor(for: profile.provider) }
    private var displayedCredits: CreditsInfo? {
        snapshot?.visibleCredits(privateMode: settings.privateDashboard, now: now)
    }
    private var canExpand: Bool {
        !demo || (settings.showSparklines && samples.count > 1) ||
            (snapshot?.windows.isEmpty == false && displayedCredits != nil)
    }
    private var pinned: Bool { profile.isPinnedToMenuBar }
    private var reconnectTitle: String { profile.repairsInEditor ? "Edit Connection" : "Sign In" }

    var body: some View {
        RetryAvailability(deadline: snapshot?.retryAfter, now: now) { deadline in
            card(waitUntil: deadline)
        }
    }

    private func card(waitUntil: Date?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if let snapshot {
                if !demo {
                    if let waitUntil {
                        let time = waitUntil.formatted(date: .abbreviated, time: .standard)
                        let warning = "Checks paused. Try again after \(time)."
                        let prefix = lastReadingLabel(for: snapshot).map { $0 + "\n" } ?? ""
                        notice(prefix + warning, login: false, waiting: true)
                    } else {
                        statusMessage(for: snapshot)
                    }
                }
                ForEach(snapshot.windows) { window in
                    PaceBarView(window: window, percentageMode: settings.percentageMode, now: now,
                                isHistorical: snapshot.state != .ok || snapshot.isStale(now: now))
                }
                if profile.provider == .antigravity && !snapshot.windows.isEmpty {
                    Text("These model pools share your Antigravity subscription.")
                        .font(.caption)
                        .foregroundStyle(.primary.opacity(0.88))
                }
                if snapshot.windows.isEmpty, snapshot.state == .ok {
                    if let credits = displayedCredits { creditsRow(credits) }
                    else { Text("No quota reported.").foregroundStyle(.primary.opacity(0.88)) }
                }
            } else {
                HStack {
                    ProgressView().controlSize(.small)
                    Text("Checking usage…").foregroundStyle(.primary.opacity(0.88))
                }
            }
            if canExpand && isExpanded { details(waiting: waitUntil != nil) }
        }
        .padding(13)
        .background(.background.opacity(0.76), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(.primary.opacity(0.10), lineWidth: 0.75))
    }

    private var header: some View {
        HStack(spacing: 8) {
            if canExpand {
                Button(action: onToggleExpand) { accountHeading }
                .buttonStyle(.plain)
                .accessibilityLabel("\(row.title), \(subtitle)")
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
                .accessibilityHint("Show or hide account details")
                .help("\(row.title) · \(subtitle)")
            } else {
                accountHeading.accessibilityElement(children: .combine)
            }
            if !demo {
                Button(action: onTogglePin) {
                    Image(systemName: pinned ? "pin.fill" : "pin")
                        .foregroundStyle(pinned ? Color.accentColor : Color.secondary)
                        .frame(width: 24, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(pinned ? "Unpin \(row.title)" : "Pin \(row.title) to the menu bar")
                .help(pinned ? "Unpin from menu bar" : "Pin to menu bar")
            }
        }
    }

    private var accountHeading: some View {
        HStack(spacing: 9) {
            Image(systemName: profile.provider.symbolName)
                .font(.body.weight(.semibold))
                .frame(width: 30, height: 30)
                .foregroundStyle(accent)
                .background(accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.headline)
                    .lineLimit(1).truncationMode(.middle)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.primary.opacity(0.88))
                    .lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 0)
            if canExpand {
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary.opacity(0.88))
            }
        }
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        var parts = [profile.provider.displayName]
        if !settings.privateDashboard {
            for part in [snapshot?.planName, row.identifier].compactMap({ $0 }) where !part.isEmpty && !parts.contains(part) {
                parts.append(part)
            }
        } else { return "Account details hidden" }
        if parts.count > 1, row.title.hasPrefix(profile.provider.displayName) { parts.removeFirst() }
        return parts.joined(separator: " · ")
    }

    // A failed edit can delay the next check without changing a saved
    // balance's state. Preserve the same freshness warning during the wait.
    private func lastReadingLabel(for reading: UsageSnapshot) -> String? {
        let hasReading = !reading.windows.isEmpty || reading.hasCurrentUsage(now: reading.fetchedAt)
        guard hasReading, reading.state != .ok || reading.isStale(now: now) ||
                reading.windows.contains(where: { !$0.isCurrent(now: now) }) else { return nil }
        return "Last reading · \(PaceCalculator.formatRelativeAge(since: reading.fetchedAt, now: now))"
    }

    @ViewBuilder private func statusMessage(for reading: UsageSnapshot) -> some View {
        switch reading.state {
        case .ok:
            if let label = lastReadingLabel(for: reading) { notice(label, login: false) }
        case .authRequired(let message):
            let privateMessage = profile.provider == .claude ? "Check the Claude Code helper and folder." :
                (profile.repairsInEditor ? "Check the account setup." : "Sign-in required.")
            notice(settings.privateDashboard ? privateMessage : message, login: true)
        case .localOnly:
            notice(reading.localUsageMessage, login: false)
        case .error(let message):
            let reason = reading.retryAfter != nil ? "You can retry now." :
                (settings.privateDashboard ? "Couldn’t refresh." : message)
            let prefix = lastReadingLabel(for: reading).map { $0 + "\n" } ?? ""
            notice(prefix + reason, login: false)
        }
    }

    private func notice(_ message: String, login: Bool, waiting: Bool = false) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            Text(message).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if login {
                Button(reconnectTitle, action: profile.repairsInEditor ? onEdit : onSignIn).accessibilityLabel("\(reconnectTitle) for \(row.title)")
            } else {
                refreshButton("Retry").disabled(waiting)
            }
        }
        .controlSize(.small)
    }

    private func refreshButton(_ title: String) -> some View {
        Button(refreshing ? "Checking…" : title) {
            refreshing = true
            Task {
                await onRefresh()
                refreshing = false
            }
        }
        .disabled(refreshing)
        .accessibilityLabel("\(title) \(row.title)")
    }

    private func details(waiting: Bool) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Divider()
            if settings.showSparklines, let latest = samples.last, let first = samples.first, samples.count > 1 {
                HStack {
                    Text("Peak quota use · 48 hours")
                    Spacer()
                    Text("\(QuotaPresentation.number(first.primaryUsedPercent)) → \(QuotaPresentation.number(latest.primaryUsedPercent))")
                }.font(.caption).foregroundStyle(.primary)
                Text("Highest used percentage across windows · \(first.timestamp.formatted(date: .abbreviated, time: .shortened)) to \(latest.timestamp.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
                let segments = samples.contiguousReadings
                let gaps = max(0, segments.count - 1)
                let coverage = gaps == 0 ? "No gaps" : "\(gaps) gap\(gaps == 1 ? "" : "s") in readings"
                if gaps > 0 { Text(coverage) }
                SparklineView(segments: segments, tint: accent, now: now)
                    .accessibilityElement(children: .ignore)
                    .accessibilityAddTraits(.isStaticText)
                    .accessibilityLabel("Highest usage trend")
                    .accessibilityValue("First reading \(QuotaPresentation.number(first.primaryUsedPercent)) used, latest \(QuotaPresentation.number(latest.primaryUsedPercent)) used. \(coverage)")
            }
            if let snapshot, !snapshot.windows.isEmpty, let credits = displayedCredits { creditsRow(credits) }
            if !demo {
                if !settings.privateDashboard {
                    Text(profile.authSource.summary)
                        .lineLimit(2).truncationMode(.middle)
                }
                if let snapshot, !snapshot.windows.isEmpty || snapshot.hasCurrentUsage(now: snapshot.fetchedAt) {
                    Text("Reading from \(snapshot.fetchedAt.formatted(date: .abbreviated, time: .shortened))")
                }
                HStack {
                    refreshButton("Refresh").disabled(waiting)
                    if !profile.provider.usesLocalUsage { Button("Sign In…", action: onSignIn).accessibilityLabel("Sign in to \(row.title)") }
                    Spacer()
                    Button("Edit…", action: onEdit).accessibilityLabel("Edit \(row.title)")
                }
                .controlSize(.small)
            }
        }
        .font(.caption)
    }

    private func creditsRow(_ credits: CreditsInfo) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            if credits.unlimited == true { Text("Unlimited credits") }
            else if let remaining = credits.remainingUSD {
                if profile.provider == .grok {
                    Text("\(remaining, format: .currency(code: "USD")) left under monthly cap")
                } else {
                    Text("\(remaining, format: .currency(code: "USD")) left")
                }
            } else if let used = credits.usedUSD {
                Text("\(used, format: .currency(code: "USD")) spent")
            }
            if let resets = credits.bankedResets, resets > 0 {
                Text("\(resets) banked reset\(resets == 1 ? "" : "s")")
            }
            if credits.unlimited != true, let note = credits.note, !note.isEmpty { Text(note) }
        }.font(.callout).monospacedDigit()
    }
}
