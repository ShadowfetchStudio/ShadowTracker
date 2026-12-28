import ShadowTrackerCore
import SwiftUI

struct PopoverDashboardView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let onOpenSettings: () -> Void
    let onAddAccount: () -> Void
    let onEditAccount: (AccountProfile) -> Void
    let onSignInAccount: (AccountProfile) -> Void
    let onQuit: () -> Void
    var onFindAccounts: () -> Void = {}
    var onManageAccounts: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filter: ProviderKind?
    @State private var search = ""
    @State private var expanded: Set<UUID> = []
    @FocusState private var searching: Bool

    private var profiles: [AccountProfile] { engine.displayedProfiles }
    private var providers: [ProviderKind] {
        let available = Set(profiles.map(\.provider))
        return ProviderKind.allCases.filter(available.contains)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if let error = engine.persistenceError {
                StorageNotice(text: error, dismiss: engine.dismissPersistenceError)
            }
            if profiles.isEmpty {
                welcome
            } else {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    accounts(at: context.date)
                }
            }
            Divider()
            footer
        }
        .frame(width: 398)
        .background(.regularMaterial)
        .onChange(of: profiles.map(\.id)) { _, ids in
            clearFilters()
            expanded.formIntersection(ids)
        }
        .onChange(of: engine.settings.privateDashboard) { clearFilters() }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("ShadowTracker").font(.headline).fixedSize().accessibilityAddTraits(.isHeader)
            Spacer()
            if engine.isDemoMode {
                Label("Preview", systemImage: "eye").labelStyle(.titleAndIcon)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary.opacity(0.88))
                Button("Exit Preview") { engine.settings.setPreview(false) }.buttonStyle(.bordered)
                    .controlSize(.small)
            } else if !profiles.isEmpty {
                if engine.isRefreshing {
                    ProgressView("Refreshing accounts").controlSize(.small).labelsHidden()
                } else if let last = engine.lastRefreshAt {
                    Text("Checked \(last, style: .time)").font(.caption).monospacedDigit().foregroundStyle(.primary.opacity(0.88))
                        .help("Last check")
                }
                Button {
                    Task { await engine.refreshAll(force: true) }
                } label: {
                    Label("Refresh all accounts", systemImage: "arrow.clockwise").frame(minWidth: 24, minHeight: 24)
                }
                .keyboardShortcut("r")
                .disabled(engine.isRefreshing)
                .help("Refresh all accounts (⌘R)")
                Button {
                    engine.settings.privateDashboard.toggle()
                } label: {
                    Label(engine.settings.privateDashboard ? "Show account details" : "Hide account details",
                          systemImage: engine.settings.privateDashboard ? "eye.slash.fill" : "eye")
                        .frame(minWidth: 24, minHeight: 24)
                }
                .help("Hide or show identifying details on the dashboard")
                Button(action: onAddAccount) { Label("Add Account", systemImage: "plus").frame(minWidth: 24, minHeight: 24) }
                    .keyboardShortcut("n")
                    .help("Add account (⌘N)")
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .controlSize(.regular)
        .padding(.horizontal, 16)
        .frame(height: 44)
    }

    @ViewBuilder private func accounts(at now: Date) -> some View {
        let rows = DashboardAccount.rows(profiles: profiles, snapshots: engine.dashboardReadings,
                                         privateMode: engine.settings.privateDashboard, filter: filter,
                                         search: search, grouping: engine.settings.groupingMode, now: now)
        VStack(spacing: 0) {
            if profiles.count > 1 { filters }
            if rows.isEmpty {
                VStack(spacing: 10) {
                    Text("No matching accounts").font(.headline)
                    Button("Clear Filters", action: clearFilters)
                }
                .frame(height: 160)
            } else {
                ScrollViewReader { proxy in
                    if search.isEmpty && filter == nil && profiles.count > 1 {
                        if let id = engine.menuBarProfile?.id, let row = rows.first(where: { $0.id == id }),
                           let window = row.snapshot?.currentWindow(now: now) {
                            Button {
                                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                                    proxy.scrollTo(row.id, anchor: .top)
                                }
                            } label: {
                                headline(row, window, now: now)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Scroll to this account")
                        } else if engine.settings.menuBarStyle == .iconAndPinned {
                            Text("Pinned quota unavailable. Check the pinned account.")
                                .font(.callout).padding(.vertical, 6)
                        }
                    }
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(rows) { row in
                                AccountCardView(
                                    row: row, samples: engine.history[row.id] ?? [], settings: engine.settings,
                                    now: now, demo: engine.isDemoMode, isExpanded: expanded.contains(row.id),
                                    onToggleExpand: {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
                                            if !expanded.insert(row.id).inserted { expanded.remove(row.id) }
                                        }
                                    },
                                    onRefresh: { await engine.refreshAccount(row.profile) },
                                    onSignIn: { onSignInAccount(row.profile) },
                                    onTogglePin: { engine.togglePin(for: row.id) },
                                    onEdit: { onEditAccount(row.profile) }
                                )
                                .id(row.id)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                    }
                    .frame(height: rows.count == 1 && !expanded.contains(rows[0].id) ? singleHeight(rows[0], now: now) : 406)
                    .onChange(of: rows.map(\.id)) { old, new in
                        if Set(old) != Set(new), let first = new.first { proxy.scrollTo(first, anchor: .top) }
                    }
                }
            }
        }
    }

    private func singleHeight(_ row: DashboardAccount, now: Date) -> CGFloat {
        guard let reading = row.snapshot else { return 110 }
        var height = 110 + reading.windows.count * 53
        // Leave room above the balance or quota for a wrapped retry notice and reading age.
        if !engine.isDemoMode {
            if let deadline = reading.retryAfter, deadline > now {
                height += reading.isStale(now: now) ? 60 : 45
            } else if reading.state == .ok && reading.isStale(now: now) {
                height += 32
            }
        }
        return CGFloat(min(406, height))
    }

    private func headline(_ row: DashboardAccount, _ window: QuotaWindow, now: Date) -> some View {
        let value = QuotaPresentation(window: window, mode: engine.settings.percentageMode, now: now)
        let pinned = engine.settings.menuBarStyle == .iconAndPinned
        return HStack(spacing: 9) {
            Image(systemName: pinned ? "pin.fill" : "gauge.with.dots.needle.67percent")
                .foregroundStyle(Color.accentColor).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(pinned ? "Pinned account" : "Tightest quota").font(.caption).foregroundStyle(.primary.opacity(0.88))
                Text("\(row.title) · \(window.title)").lineLimit(1).truncationMode(.middle)
                    .font(.callout.weight(.medium))
            }
            Spacer(minLength: 2)
            Text(value.label).font(.title3.weight(.semibold)).monospacedDigit().fixedSize()
            Image(systemName: "arrow.down").imageScale(.small).foregroundStyle(.primary.opacity(0.88))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var filters: some View {
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass").foregroundStyle(.primary.opacity(0.88)).accessibilityHidden(true)
                TextField("Find an account", text: $search)
                    .textFieldStyle(.plain).focused($searching)
                    .onExitCommand { clearFilters() }
                if !search.isEmpty {
                    Button { search = "" } label: {
                        Label("Clear search", systemImage: "xmark.circle.fill")
                    }.buttonStyle(.borderless).labelStyle(.iconOnly)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 27)
            .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(searching ? Color.accentColor : .clear))
            if providers.count > 1 {
                Picker("Filter by provider", selection: $filter) {
                    Text("All providers").tag(nil as ProviderKind?)
                    ForEach(providers) { kind in Text(kind.displayName).tag(Optional(kind)) }
                }
                .labelsHidden().fixedSize()
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
    }

    private func clearFilters() {
        search = ""
        filter = nil
        searching = false
    }

    private var welcome: some View {
        let paused = !engine.profiles.isEmpty
        return VStack(spacing: 14) {
            Image(systemName: paused ? "pause.circle" : "gauge.with.dots.needle.67percent")
                .font(.system(size: 36, weight: .medium))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text(paused ? "Tracking is paused" : "Know what’s left").font(.title2.weight(.semibold))
                Text(paused ? "Turn on an account in Settings to resume updates." :
                        "See usage and reset times for Codex, Claude, Antigravity, Grok and Muse in your menu bar.")
                    .foregroundStyle(.primary.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if paused {
                Button("Manage Accounts…", action: onManageAccounts).buttonStyle(.borderedProminent)
            } else {
                HStack(spacing: 10) {
                    Button("Add Account…", action: onAddAccount)
                        .buttonStyle(.borderedProminent).keyboardShortcut("n")
                    Button("Find Local Accounts…", action: onFindAccounts)
                        .keyboardShortcut("l", modifiers: [.command, .option])
                        .help("Find local accounts (⌥⌘L)")
                }
                Text("Only accounts you choose will be checked.")
                    .font(.callout).foregroundStyle(.primary.opacity(0.88))
                Button("Explore with Sample Data") { engine.settings.setPreview(true) }
                    .buttonStyle(.link)
            }
        }
        .multilineTextAlignment(.center).padding(.horizontal, 28)
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        HStack(spacing: 14) {
            Button(action: onOpenSettings) { Label("Settings…", systemImage: "gearshape") }
                .keyboardShortcut(",")
            if !engine.isDemoMode && !profiles.isEmpty {
                Button("Find Accounts…", action: onFindAccounts)
                    .keyboardShortcut("l", modifiers: [.command, .option])
                    .help("Find local accounts (⌥⌘L)")
            }
            Spacer()
            Button("Quit", action: onQuit).keyboardShortcut("q")
        }
        .font(.callout)
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .padding(.horizontal, 16)
        .frame(height: 38)
    }
}

struct StorageNotice: View {
    let text: String
    let dismiss: () -> Void
    var body: some View {
        HStack {
            Label(text, systemImage: "exclamationmark.triangle")
                .font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button("Dismiss", action: dismiss).controlSize(.small)
        }
        .padding(10).background(.orange.opacity(0.1))
    }
}
