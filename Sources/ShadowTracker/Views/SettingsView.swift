import ServiceManagement
import ShadowTrackerCore
import SwiftUI

struct SettingsView: View {
    enum Tab { case general, accounts, display, help }
    @ObservedObject var engine: UsageMonitorEngine
    let onSignInAccount: (AccountProfile) -> Void
    let onEdit: (AccountProfile?) -> Void
    let onFind: () -> Void
    @State var tab: Tab = .general
    @State private var loginStatus = SMAppService.mainApp.status
    @State private var loginError: String?
    @State private var removal: AccountProfile?

    var body: some View {
        VStack(spacing: 0) {
            if let message = engine.persistenceError {
                StorageNotice(text: message, dismiss: engine.dismissPersistenceError)
            }
            if engine.hasPendingCleanup {
                HStack {
                    Label("Some account data still needs to be removed.", systemImage: "exclamationmark.triangle")
                    Spacer()
                    Button("Retry Cleanup", action: engine.retryCleanup)
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
            }
            Picker("Settings section", selection: $tab) {
                Text("General").tag(Tab.general)
                Text("Accounts").tag(Tab.accounts)
                Text("Display").tag(Tab.display)
                Text("Help & About").tag(Tab.help)
            }
            .labelsHidden().pickerStyle(.segmented).fixedSize().padding(.vertical, 12)
            Divider()
            Group {
                switch tab {
                case .general: general
                case .accounts: accounts
                case .display: display
                case .help: help
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 630, height: 480)
        .background(Color(nsColor: .windowBackgroundColor))
        .alert("Remove \(removal?.label ?? "account")?", isPresented: Binding(
            get: { removal != nil }, set: { if !$0 { removal = nil } }
        ), presenting: removal) { account in
            Button("Cancel", role: .cancel) {}.keyboardShortcut(.defaultAction)
            Button("Remove Account", role: .destructive) {
                guard engine.profiles.contains(account) else { return }
                engine.deleteProfile(id: account.id)
            }
        } message: { account in
            let identifier = engine.snapshots[account.id]?.accountEmail ?? account.accountIdentifier
            let details = [identifier, account.authSource.summary].compactMap { $0 }.joined(separator: " · ")
            Text("Row \(account.sortOrder + 1) · \(account.provider.displayName) · \(details)\n\nThis removes the profile, usage history and any connection saved by ShadowTracker. Your provider subscription and external sign-ins stay active.")
        }
    }

    private var general: some View {
        Form {
            Section {
                Picker("Refresh usage", selection: $engine.settings.refreshIntervalSeconds) {
                    ForEach(AppSettings.availableRefreshIntervals, id: \.seconds) { option in
                        Text(option.label).tag(option.seconds)
                    }
                }
            } footer: {
                Text("ShadowTracker also checks for updates on wake and when you open the menu after 20 seconds.").foregroundStyle(Color.primary.opacity(0.9))
            }
            Section {
                Toggle("Launch at login", isOn: Binding(
                    get: { loginStatus == .enabled || loginStatus == .requiresApproval },
                    set: setLogin
                ))
                if loginStatus == .requiresApproval || loginError != nil {
                    Text(loginError ?? "Allow ShadowTracker in System Settings → General → Login Items & Extensions.")
                    Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                }
                Toggle("Preview with sample data", isOn: Binding(
                    get: { engine.isDemoMode }, set: { engine.settings.setPreview($0) }
                ))
            } footer: {
                Text("Preview pauses real updates and keeps sample accounts separate.").foregroundStyle(Color.primary.opacity(0.9))
            }
        }
        .formStyle(.grouped)
        .onAppear { refreshLogin() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshLogin()
        }
    }

    private func refreshLogin() {
        let status = SMAppService.mainApp.status
        if status != loginStatus { loginError = nil }
        loginStatus = status
    }

    private func setLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = "Couldn’t change launch at login. Check that ShadowTracker is installed in Applications and allowed in Login Items."
        }
        loginStatus = SMAppService.mainApp.status
    }

    private var accounts: some View {
        VStack(spacing: 0) {
            if engine.isDemoMode {
                ContentUnavailableView {
                    Label("Preview is on", systemImage: "eye")
                } description: {
                    Text("Exit preview to manage your real accounts.")
                } actions: {
                    Button("Exit Preview") { engine.settings.setPreview(false) }
                }
            } else {
                HStack {
                    Text("Accounts (\(engine.profiles.count))").font(.headline)
                    Spacer()
                    Button("Find Local Accounts…", action: onFind)
                        .keyboardShortcut("l", modifiers: [.command, .option])
                        .help("Find local accounts (⌥⌘L)")
                    Button("Add Account…") { onEdit(nil) }.buttonStyle(.borderedProminent).keyboardShortcut("n")
                }
                .padding(.horizontal, 18).padding(.vertical, 12)
                if engine.profiles.isEmpty {
                    ContentUnavailableView("No accounts yet", systemImage: "person.crop.circle.badge.plus",
                                           description: Text("Add an account or select profiles already on your Mac."))
                } else {
                    let readings = engine.dashboardReadings
                    List {
                        ForEach(engine.profiles) { profile in
                            accountRow(profile, loaded: readings[profile.id])
                        }
                        .onMove { engine.moveProfiles(from: $0, to: $1) }
                    }
                    .listStyle(.inset(alternatesRowBackgrounds: true))
                    Text("Drag accounts or choose Move Up or Move Down in More actions. Select Custom Order in Display to use this order in the menu.")
                        .font(.caption).foregroundStyle(.primary.opacity(0.88)).padding(10)
                }
            }
        }
    }

    private func accountRow(_ profile: AccountProfile, loaded: UsageSnapshot?) -> some View {
        let id = profile.id
        let identifier = loaded?.accountEmail ?? profile.accountIdentifier ?? profile.authSource.summary
        let spoken = "\(profile.provider.displayName), \(profile.label), \(identifier), row \(profile.sortOrder + 1)"
        let pinned = profile.isPinnedToMenuBar
        let ambiguous = engine.profiles.contains {
            $0.id != id && $0.provider == profile.provider && $0.label == profile.label
        }
        return HStack(spacing: 10) {
            Image(systemName: profile.provider.symbolName)
                .foregroundStyle(ProviderTheme.accentColor(for: profile.provider))
                .frame(width: 22).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(ambiguous ? "\(profile.sortOrder + 1). \(profile.label)" : profile.label).font(.headline)
                Text("\(profile.provider.displayName) · \(identifier)").font(.caption).foregroundStyle(.primary.opacity(0.88))
            }
            .lineLimit(1).truncationMode(.middle).help(spoken)
            .accessibilityElement(children: .ignore).accessibilityAddTraits(.isStaticText)
            .accessibilityLabel(spoken)
            Spacer()
            RetryAvailability(deadline: profile.isEnabled ? loaded?.retryAfter : nil, now: Date()) { deadline in
                if let deadline {
                    let time = deadline.formatted(date: .abbreviated, time: .standard)
                    Text("Retry after \(deadline.formatted(date: .abbreviated, time: .omitted))\n\(deadline.formatted(date: .omitted, time: .standard))")
                        .multilineTextAlignment(.trailing)
                        .accessibilityLabel("Retry after \(time)")
                        .help("Retry after \(time)")
                } else {
                    let status = accountStatus(profile, loaded)
                    Text(status)
                        .help(loaded?.retryAfter != nil ? status : loaded?.state.statusMessage ?? profile.authSource.summary)
                }
            }
            .font(.callout).fixedSize()
            Button(profile.isEnabled ? "Pause" : "Resume") {
                var changed = profile
                changed.isEnabled.toggle()
                engine.updateProfile(changed)
            }
            .accessibilityLabel("\(profile.isEnabled ? "Pause" : "Resume") \(spoken)")
            Button("Edit…") { onEdit(profile) }.accessibilityLabel("Edit \(spoken)")
            Menu {
                if profile.isEnabled && !profile.provider.usesLocalUsage {
                    Button("Sign In…") { onSignInAccount(profile) }
                }
                Button(pinned ? "Unpin" : "Pin to Menu Bar") { engine.togglePin(for: id) }
                    .disabled(!profile.isEnabled)
                Button("Move Up") { engine.moveProfiles(from: IndexSet(integer: profile.sortOrder), to: profile.sortOrder - 1) }
                    .disabled(profile.sortOrder == 0)
                Button("Move Down") { engine.moveProfiles(from: IndexSet(integer: profile.sortOrder), to: profile.sortOrder + 2) }
                    .disabled(profile.sortOrder >= engine.profiles.count - 1)
                Divider()
                Button("Remove Account…", role: .destructive) { removal = profile }
            } label: {
                Label("More actions for \(spoken)", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
            }
            .menuStyle(.borderlessButton).fixedSize()
            .accessibilityLabel("More actions for \(spoken)").help("More actions for \(spoken)")
        }
        .controlSize(.small)
        .buttonStyle(.plain)
        .padding(.vertical, 5)
    }

    private func accountStatus(_ profile: AccountProfile, _ reading: UsageSnapshot?) -> String {
        guard profile.isEnabled else { return "Paused" }
        guard let reading else { return "No reading yet" }
        switch reading.state {
        case .ok:
            guard reading.hasCurrentUsage() else { return "Out of date" }
            return profile.isPinnedToMenuBar ? "Pinned" : "Tracking"
        case .localOnly: return profile.provider == .muse ? "Inactive plan" : "Local only"
        case .authRequired: return profile.repairsInEditor ? "Check setup" : "Sign in"
        case .error: return reading.retryAfter != nil ? "Retry in dashboard" : "Check failed"
        }
    }

    private var display: some View {
        Form {
            Section("Menu Bar") {
                Picker("Show", selection: $engine.settings.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases, id: \.self) { style in
                        Text(style.title).tag(style)
                    }
                }
                if engine.settings.menuBarStyle == .iconAndPinned {
                    if let pin = engine.profiles.first(where: \.isPinnedToMenuBar) {
                        LabeledContent("Pinned account", value: engine.dashboardTitle(for: pin))
                    } else {
                        Button("Choose an account to pin…") { tab = .accounts }
                    }
                }
                Picker("Quota", selection: $engine.settings.percentageMode) {
                    ForEach(DisplayPercentageMode.allCases, id: \.self) { mode in Text(mode.title).tag(mode) }
                }
            }
            Section {
                Picker("Order", selection: $engine.settings.groupingMode) {
                    ForEach(AccountGroupingMode.allCases, id: \.self) { mode in Text(mode.title).tag(mode) }
                }
                Toggle("Show usage trends", isOn: $engine.settings.showSparklines)
                Toggle("Hide account details on the dashboard", isOn: $engine.settings.privateDashboard)
                    .toggleStyle(.checkbox)
            } footer: {
                Text("Hides labels, email addresses and sources in the menu and tooltip. Settings and setup windows still show identifying details.").foregroundStyle(Color.primary.opacity(0.9))
            }
        }.formStyle(.grouped)
    }

    private var help: some View {
        Form {
            Section("ShadowTracker · \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Development")") {
                Text("The gauge follows the tightest current quota or your pinned account. A dash means there’s no current reading. A bar’s vertical mark shows even usage over the reset period.")
                Text("Choose an account to see its trend and connection. Sign in after a session expires. For connection errors, try Refresh. To stop checking without removing a profile, use Pause.")
                Text("Claude reads a local status line. Antigravity model pools share one subscription. Removing an account here never cancels a provider plan.")
            }
            Section("Privacy and support") {
                Text("After removing an account, use Retry Cleanup here if Keychain or storage was unavailable. Restore unreadable account files from your own backup while the app is closed.")
                Text("ShadowTracker saves settings and readings on this Mac. It checks selected profiles with their providers and stores its own connection secrets in Keychain.")
                Link("Project help on GitHub", destination: URL(string: "https://github.com/ShadowfetchStudio/ShadowTracker")!)
                Text("ShadowfetchStudio · MIT License").foregroundStyle(.primary.opacity(0.88))
            }
        }.formStyle(.grouped)
    }
}
