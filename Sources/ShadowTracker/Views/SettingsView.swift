import ServiceManagement
import ShadowTrackerCore
import SwiftUI

/// Native macOS Settings window using grouped forms and standard preference tabs.
struct SettingsView: View {
    @ObservedObject var engine: UsageMonitorEngine
    let onSignInAccount: (AccountProfile) -> Void
    @State private var launchAtLogin: Bool = (SMAppService.mainApp.status == .enabled)
    @State private var editingProfile: AccountProfile? = nil
    @State private var showingAddSheet: Bool = false

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }

            accountsTab
                .tabItem { Label("Accounts", systemImage: "person.2") }

            displayTab
                .tabItem { Label("Display", systemImage: "menubar.rectangle") }

            aboutTab
                .tabItem { Label("About", systemImage: "info.circle") }
        }
        .frame(width: 560, height: 430)
        .sheet(isPresented: $showingAddSheet) {
            AddEditAccountSheet(
                engine: engine,
                existingProfile: nil,
                onSave: { profile in
                    engine.addProfile(profile)
                    showingAddSheet = false
                },
                onSignIn: { draft in
                    showingAddSheet = false
                    onSignInAccount(draft)
                },
                onCancel: { showingAddSheet = false }
            )
        }
        .sheet(item: $editingProfile) { profile in
            AddEditAccountSheet(
                engine: engine,
                existingProfile: profile,
                onSave: { updated in
                    engine.updateProfile(updated)
                    editingProfile = nil
                },
                onSignIn: { draft in
                    editingProfile = nil
                    onSignInAccount(draft)
                },
                onCancel: { editingProfile = nil }
            )
        }
    }

    // MARK: - General

    private var generalTab: some View {
        Form {
            Section("Polling & Updates") {
                Picker("Refresh Frequency", selection: $engine.settings.refreshIntervalSeconds) {
                    ForEach(AppSettings.availableRefreshIntervals, id: \.seconds) { option in
                        Text(option.label).tag(option.seconds)
                    }
                }
                Text("ShadowTracker also refreshes automatically when your Mac wakes from sleep or when you open the menu bar dropdown.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("System") {
                Toggle("Launch ShadowTracker at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        do {
                            if enabled {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                        } catch {
                            launchAtLogin = (SMAppService.mainApp.status == .enabled)
                        }
                    }

                Toggle("Preview with Demo Data", isOn: $engine.settings.forceDemoMode)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Accounts (Multi-Account Manager)

    private var accountsTab: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Track separate personal, work, or team accounts for each AI provider.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Scan Local") {
                    engine.scanLocalAccounts()
                }
                .controlSize(.small)

                Button {
                    showingAddSheet = true
                } label: {
                    Label("Add Account", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)

            Divider()

            if engine.profiles.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(.secondary)
                    Text("No accounts configured")
                        .font(.headline)
                    Text("Click Scan Local to detect installed CLIs or Add Account to configure multiple profiles.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(engine.profiles) { profile in
                        HStack(spacing: 10) {
                            Image(systemName: profile.provider.symbolName)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(ProviderTheme.accentColor(for: profile.provider))
                                .frame(width: 22)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(profile.label)
                                        .font(.system(size: 12.5, weight: .semibold))
                                    if profile.isPinnedToMenuBar {
                                        Image(systemName: "pin.fill")
                                            .font(.system(size: 9))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Text("\(profile.provider.displayName) · \(profile.authSource.summary)")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            let isVerified = engine.snapshots[profile.id]?.state.isUsable == true
                            Image(systemName: isVerified ? "checkmark.seal.fill" : "exclamationmark.circle")
                                .font(.system(size: 12))
                                .foregroundStyle(isVerified ? Color(nsColor: .systemGreen) : Color(nsColor: .systemOrange))
                                .help(isVerified ? "Verified" : "Sign in to verify")

                            Button("Sign In") {
                                onSignInAccount(profile)
                            }
                            .controlSize(.small)

                            Button {
                                engine.togglePin(for: profile.id)
                            } label: {
                                Image(systemName: profile.isPinnedToMenuBar ? "pin.slash" : "pin")
                            }
                            .buttonStyle(.borderless)
                            .help("Pin to Menu Bar")

                            Button("Edit") {
                                editingProfile = profile
                            }
                            .controlSize(.small)

                            Button(role: .destructive) {
                                engine.deleteProfile(id: profile.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .help("Remove Account")
                        }
                        .padding(.vertical, 3)
                    }
                    .onMove { source, dest in
                        engine.moveProfiles(from: source, to: dest)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
    }

    // MARK: - Display

    private var displayTab: some View {
        Form {
            Section("Menu Bar") {
                Picker("Menu Bar Style", selection: $engine.settings.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases, id: \.self) { style in
                        Text(style.title).tag(style)
                    }
                }
            }

            Section("Dropdown Popover") {
                Picker("Quota Format", selection: $engine.settings.percentageMode) {
                    ForEach(DisplayPercentageMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                Picker("Account Organization", selection: $engine.settings.groupingMode) {
                    ForEach(AccountGroupingMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                Toggle("Show 48-Hour Trend Sparklines", isOn: $engine.settings.showSparklines)
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - About

    private var aboutTab: some View {
        VStack(spacing: 12) {
            Image(systemName: "gauge.with.dots.needle.67percent")
                .font(.system(size: 42, weight: .regular))
                .foregroundStyle(.primary)

            Text("ShadowTracker")
                .font(.title2.weight(.semibold))

            Text("Native macOS AI Usage & Multi-Account Monitor")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text("Tracks Muse, Grok, Codex, Antigravity, and Claude with separate per-account quotas, even-pace bars, and live reset countdowns.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)

            Divider()
                .frame(width: 240)
                .padding(.vertical, 4)

            Text("Built by ShadowfetchStudio · Open Source (MIT)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
