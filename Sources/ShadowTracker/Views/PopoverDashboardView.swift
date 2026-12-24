import ShadowTrackerCore
import SwiftUI

/// Primary dropdown popover anchored to the macOS menu bar.
struct PopoverDashboardView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let onOpenSettings: () -> Void
    let onAddAccount: () -> Void
    let onEditAccount: (AccountProfile) -> Void
    let onSignInAccount: (AccountProfile) -> Void
    let onQuit: () -> Void

    @State private var selectedFilter: ProviderKind? = nil
    @State private var expandedAccountIDs: Set<UUID> = []
    @State private var scanFeedback: String? = nil

    private var activeProfiles: [AccountProfile] {
        let base = engine.displayedProfiles
        let filtered = selectedFilter.map { kind in base.filter { $0.provider == kind } } ?? base

        switch engine.settings.groupingMode {
        case .byProvider:
            return filtered.sorted {
                if $0.provider != $1.provider {
                    let order = ProviderKind.allCases
                    return (order.firstIndex(of: $0.provider) ?? 0) < (order.firstIndex(of: $1.provider) ?? 0)
                }
                return ($0.sortOrder, $0.label) < ($1.sortOrder, $1.label)
            }
        case .byUrgency:
            return filtered.sorted { lhs, rhs in
                let lu = engine.snapshots[lhs.id]?.primaryWindow?.usedPercent ?? -1
                let ru = engine.snapshots[rhs.id]?.primaryWindow?.usedPercent ?? -1
                if lu != ru { return lu > ru }
                return lhs.label < rhs.label
            }
        case .customOrder:
            return filtered.sorted { ($0.sortOrder, $0.label) < ($1.sortOrder, $1.label) }
        }
    }

    private var availableProviders: [ProviderKind] {
        let present = Set(engine.displayedProfiles.map(\.provider))
        return ProviderKind.allCases.filter { present.contains($0) }
    }

    private var criticalAccounts: [AccountProfile] {
        engine.displayedProfiles.filter { profile in
            guard let snap = engine.snapshots[profile.id], snap.state.isUsable else { return false }
            return PaceCalculator.worstZone(for: snap) == .critical
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider().opacity(0.6)

            if !availableProviders.isEmpty {
                filterStrip
            }

            if !criticalAccounts.isEmpty {
                redZoneBanner
            }

            if let scanFeedback {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(nsColor: .systemGreen))
                    Text(scanFeedback)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.primary.opacity(0.035))
            }

            if activeProfiles.isEmpty {
                emptyState
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 8) {
                        if engine.settings.groupingMode == .byProvider && selectedFilter == nil {
                            groupedAccountList
                        } else {
                            ForEach(activeProfiles) { profile in
                                accountCard(for: profile)
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
                .frame(maxHeight: 460)
            }

            Divider().opacity(0.6)
            footerBar
        }
        .frame(width: 372)
        .background(.ultraThinMaterial)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "gauge.with.dots.needle.67percent")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("ShadowTracker")
                    .font(.system(size: 13.5, weight: .semibold))
            }

            if engine.settings.forceDemoMode {
                Text("DEMO")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color(nsColor: .systemBlue))
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill(Color(nsColor: .systemBlue).opacity(0.14))
                    )
            }

            Spacer()

            if engine.isRefreshing {
                ProgressView()
                    .controlSize(.mini)
                    .padding(.trailing, 2)
            } else if let last = engine.lastRefreshAt {
                Text(PaceCalculator.formatRelativeAge(since: last))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }

            Button {
                Task { await engine.refreshAll(force: true) }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Refresh All Accounts (⌘R)")
            .keyboardShortcut("r", modifiers: .command)

            Button(action: onAddAccount) {
                Image(systemName: "plus")
                    .font(.system(size: 12.5, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Add AI Account")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Filter Strip

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                filterPill(title: "All", count: engine.displayedProfiles.count, isSelected: selectedFilter == nil) {
                    withAnimation(.snappy(duration: 0.18)) { selectedFilter = nil }
                }
                ForEach(availableProviders) { kind in
                    let count = engine.displayedProfiles.filter { $0.provider == kind }.count
                    filterPill(title: kind.displayName, count: count > 1 ? count : nil, isSelected: selectedFilter == kind) {
                        withAnimation(.snappy(duration: 0.18)) {
                            selectedFilter = (selectedFilter == kind) ? nil : kind
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .background(Color.primary.opacity(0.02))
    }

    private func filterPill(title: String, count: Int?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                if let count {
                    Text("\(count)")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded).monospacedDigit())
                        .padding(.horizontal, 4.5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule().fill(isSelected ? Color.white.opacity(0.24) : Color.primary.opacity(0.08))
                        )
                }
            }
            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.85))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.06))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Red Zone Banner

    private var redZoneBanner: some View {
        let names = criticalAccounts.prefix(2).map(\.label).joined(separator: ", ")
        let suffix = criticalAccounts.count > 2 ? " +\(criticalAccounts.count - 2) more" : ""
        return HStack(spacing: 7) {
            Image(systemName: "flame.fill")
                .font(.system(size: 11))
                .foregroundStyle(Color(nsColor: .systemRed))
            Text("High usage pace: \(names)\(suffix)")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6.5)
        .background(Color(nsColor: .systemRed).opacity(0.11))
    }

    // MARK: - Grouped Account List

    @ViewBuilder
    private var groupedAccountList: some View {
        let grouped = Dictionary(grouping: activeProfiles, by: \.provider)
        ForEach(ProviderKind.allCases) { provider in
            if let list = grouped[provider], !list.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(provider.displayName.uppercased())
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .tracking(0.5)
                        if list.count > 1 {
                            Text("· \(list.count) accounts")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.tertiary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)

                    ForEach(list) { profile in
                        accountCard(for: profile)
                    }
                }
            }
        }
    }

    private func accountCard(for profile: AccountProfile) -> some View {
        AccountCardView(
            profile: profile,
            snapshot: engine.snapshots[profile.id],
            samples: engine.history[profile.id] ?? [],
            percentageMode: engine.settings.percentageMode,
            showSparkline: engine.settings.showSparklines,
            isExpanded: expandedAccountIDs.contains(profile.id),
            onToggleExpand: {
                withAnimation(.snappy(duration: 0.22)) {
                    if expandedAccountIDs.contains(profile.id) {
                        expandedAccountIDs.remove(profile.id)
                    } else {
                        expandedAccountIDs.insert(profile.id)
                    }
                }
            },
            onRefresh: {
                Task { await engine.refreshAccount(profile) }
            },
            onSignIn: {
                onSignInAccount(profile)
            },
            onTogglePin: {
                engine.togglePin(for: profile.id)
            },
            onEdit: {
                onEditAccount(profile)
            }
        )
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "gauge.with.dots.needle.33percent")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.secondary)
            Text("No AI Accounts Added Yet")
                .font(.system(size: 13, weight: .semibold))
            Text("Track Muse, Grok, Codex, Antigravity, and Claude — including multiple separate accounts per provider.")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)

            HStack(spacing: 8) {
                Button("Scan Local Accounts") {
                    triggerScan()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button("Add Account") {
                    onAddAccount()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Button("Preview with Demo Data") {
                engine.settings.forceDemoMode = true
            }
            .buttonStyle(.link)
            .font(.system(size: 11))
        }
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack(spacing: 10) {
            Button {
                triggerScan()
            } label: {
                Label("Scan", systemImage: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)

            if engine.settings.forceDemoMode {
                Button("Exit Demo") {
                    engine.settings.forceDemoMode = false
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(nsColor: .systemBlue))
            }

            Spacer()

            Button(action: onOpenSettings) {
                Label("Settings…", systemImage: "gearshape")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .keyboardShortcut(",", modifiers: .command)

            Button(action: onQuit) {
                Text("Quit")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .keyboardShortcut("q", modifiers: .command)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }

    private func triggerScan() {
        let added = engine.scanLocalAccounts()
        withAnimation {
            scanFeedback = added > 0
                ? "Found \(added) new local account\(added == 1 ? "" : "s")."
                : "All local accounts are already tracked."
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            withAnimation { scanFeedback = nil }
        }
    }
}
