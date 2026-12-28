import AppKit
import Combine
import ShadowTrackerCore
import SwiftUI

/// Owns the macOS menu bar NSStatusItem, translucent NSPopover, right-click menu,
/// native Settings window, and Add/Edit account window.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate, NSWindowDelegate {
    private let engine: UsageMonitorEngine
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var settingsWindow: NSWindow?
    // nil identifies the unsaved Add draft. Each saved account owns its own editor.
    private var editors: [UUID?: NSWindow] = [:]
    private var authorizations: [UUID: NSWindow] = [:]
    private var discoveryWindow: NSWindow?
    private var expiryTask: Task<Void, Never>?
    private var cancellables: Set<AnyCancellable> = []

    init(engine: UsageMonitorEngine) {
        self.engine = engine
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.popover = NSPopover()
        super.init()

        configureStatusItem()
        configurePopover()
        observeEngine()
        observeSystemWake()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateStatusItemVisuals()
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        popover.delegate = self

        let rootView = PopoverDashboardView(
            engine: engine,
            onOpenSettings: { [weak self] in
                self?.closePopover()
                self?.openSettingsWindow()
            },
            onAddAccount: { [weak self] in
                self?.closePopover()
                self?.openAccountEditor(profile: nil)
            },
            onEditAccount: { [weak self] profile in
                self?.closePopover()
                self?.openAccountEditor(profile: profile)
            },
            onSignInAccount: { [weak self] profile in
                self?.closePopover()
                self?.openSignInWindow(for: profile)
            },
            onQuit: { NSApplication.shared.terminate(nil) },
            onFindAccounts: { [weak self] in self?.findAccounts() },
            onManageAccounts: { [weak self] in self?.openSettingsWindow(tab: .accounts) }
        )
        popover.contentViewController = NSHostingController(rootView: rootView)
    }

    private func observeEngine() {
        Publishers.CombineLatest3(
            engine.$snapshots,
            engine.$profiles,
            engine.$settings
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] _, _, _ in
            guard let self else { return }
            if engine.isDemoMode {
                discoveryWindow?.close()
                for id in Array(authorizations.keys) { dismissSignIn(id) }
            }
            updateStatusItemVisuals()
        }
        .store(in: &cancellables)

        engine.$profiles.combineLatest(engine.$settings.map(\.privateDashboard).removeDuplicates())
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refreshEditorTitles() }
            .store(in: &cancellables)
    }

    private func observeSystemWake() {
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.updateStatusItemVisuals()
                    await self?.engine.refreshAll(force: true)
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Menu Bar Icon Rendering

    private func updateStatusItemVisuals() {
        guard let button = statusItem.button else { return }
        expiryTask?.cancel()
        let profile = engine.menuBarProfile
        let now = Date()
        let window = profile.flatMap { engine.snapshots[$0.id]?.currentWindow(now: now) }
        let value = window.map { QuotaPresentation(window: $0, mode: engine.settings.percentageMode, now: now) }
        button.image = Self.renderGaugeTemplateImage(percent: value?.percent)
        let preview = engine.isDemoMode ? "Preview · " : ""
        let unavailable = !engine.displayedProfiles.isEmpty
        let title: String
        if engine.isDemoMode { title = "Preview" }
        else if engine.settings.menuBarStyle == .iconOnly { title = "" }
        else { title = value.map { QuotaPresentation.number($0.percent) } ?? (unavailable ? "–" : "") }
        button.attributedTitle = NSAttributedString(
            string: title.isEmpty ? "" : " \(title)",
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)]
        )
        if let profile, let window, let value {
            let name = engine.dashboardTitle(for: profile)
            button.toolTip = "\(preview)\(name) · \(window.title) · \(value.label)"
            if let fetched = engine.snapshots[profile.id]?.fetchedAt {
                let staleAt = fetched.addingTimeInterval(35 * 60)
                let expires = min(staleAt, window.resetsAt ?? staleAt)
                let delay = min(2100, max(0.1, expires.timeIntervalSinceNow + 0.05))
                expiryTask = Task { [weak self] in
                    do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                    self?.updateStatusItemVisuals()
                }
            }
        } else {
            button.toolTip = unavailable ? "No current quota. Open ShadowTracker to check accounts." : "Open ShadowTracker"
        }
        button.setAccessibilityLabel("ShadowTracker")
        button.setAccessibilityValue(button.toolTip)
    }

    /// Crisp 18x18pt Apple-native template gauge icon that adapts automatically to light/dark menu bars.
    private static func renderGaugeTemplateImage(percent: Double?) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let radius: CGFloat = 6.6
            let startAngle: CGFloat = 225
            let totalSweep: CGFloat = 270

            // Subtle background track arc
            let track = NSBezierPath()
            track.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: startAngle,
                endAngle: startAngle - totalSweep,
                clockwise: true
            )
            track.lineWidth = 2.0
            track.lineCapStyle = .round
            NSColor.labelColor.withAlphaComponent(0.32).setStroke()
            track.stroke()

            guard let percent else {
                let dash = NSBezierPath()
                dash.move(to: NSPoint(x: center.x - 2, y: center.y))
                dash.line(to: NSPoint(x: center.x + 2, y: center.y))
                dash.lineWidth = 1.8
                dash.lineCapStyle = .round
                NSColor.labelColor.setStroke()
                dash.stroke()
                return true
            }
            if percent > 0 {
                let fill = NSBezierPath()
                fill.appendArc(withCenter: center, radius: radius, startAngle: startAngle,
                               endAngle: startAngle - totalSweep * CGFloat(percent / 100), clockwise: true)
                fill.lineWidth = 2.2
                fill.lineCapStyle = .round
                NSColor.labelColor.setStroke()
                fill.stroke()
            }

            // Crisp center dot
            let dotRect = NSRect(x: center.x - 1.6, y: center.y - 1.6, width: 3.2, height: 3.2)
            NSColor.labelColor.setFill()
            NSBezierPath(ovalIn: dotRect).fill()

            return true
        }
        image.isTemplate = true
        return image
    }

    // MARK: - Actions

    @objc private func handleStatusItemClick(_ sender: AnyObject?) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }
        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showDashboard()
        }
    }

    func showDashboard() {
        guard let button = statusItem.button, !popover.isShown else { return }
        engine.refreshIfStale(maxAge: 20)
        updateStatusItemVisuals()
        popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    private func showContextMenu() {
        let menu = NSMenu()
        if engine.isDemoMode {
            menu.addItem(withTitle: "Exit Preview", action: #selector(exitPreview), keyEquivalent: "").target = self
        } else {
            menu.addItem(withTitle: "Refresh Now", action: #selector(menuRefresh), keyEquivalent: "r").target = self
            let find = menu.addItem(withTitle: "Find Local Accounts…", action: #selector(menuScan), keyEquivalent: "l")
            find.keyEquivalentModifierMask = [.command, .option]
            find.target = self
            menu.addItem(withTitle: "Add Account…", action: #selector(menuAddAccount), keyEquivalent: "n").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit ShadowTracker", action: #selector(menuQuit), keyEquivalent: "q").target = self

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuRefresh() {
        Task { await engine.refreshAll(force: true) }
    }

    @objc private func menuScan() {
        findAccounts()
    }

    @objc private func exitPreview() { engine.settings.setPreview(false) }

    @objc private func menuAddAccount() {
        openAccountEditor(profile: nil)
    }

    @objc private func menuOpenSettings() {
        openSettingsWindow()
    }

    @objc private func menuQuit() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Native Windows

    private func makeWindow<V: View>(_ title: String, view: V) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = title
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    private func present(_ window: NSWindow) {
        closePopover()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func openSettingsWindow(tab: SettingsView.Tab? = nil) {
        if let existing = settingsWindow, tab == nil { present(existing); return }
        settingsWindow?.close()
        let view = SettingsView(
            engine: engine,
            onSignInAccount: { [weak self] in self?.openSignInWindow(for: $0) },
            onEdit: { [weak self] in self?.openAccountEditor(profile: $0) },
            onFind: { [weak self] in self?.findAccounts() },
            tab: tab ?? .general
        )
        let window = makeWindow("ShadowTracker Settings", view: view)
        settingsWindow = window
        present(window)
    }

    private func findAccounts() {
        guard !engine.isDemoMode else { return }
        if let existing = discoveryWindow { present(existing); return }
        let view = LocalAccountsView(
            engine: engine,
            onImported: { [weak self] in
                self?.discoveryWindow?.close()
                self?.showDashboard()
            },
            onManual: { [weak self] in
                self?.discoveryWindow?.close()
                self?.openAccountEditor(profile: nil)
            },
            onCancel: { [weak self] in self?.discoveryWindow?.close() }
        )
        let window = makeWindow("Find Local Accounts", view: view)
        discoveryWindow = window
        present(window)
    }

    private func refreshEditorTitles() {
        guard !editors.isEmpty else { return }
        // Drafts belong to saved accounts even while the dashboard shows samples.
        // Keep state before the label so a literal name cannot mimic a paused row.
        let hidden = engine.settings.privateDashboard
        let names = DashboardAccount.titles(engine.profiles, privateMode: hidden)
        var remaining = editors
        for account in engine.profiles {
            guard let editor = remaining.removeValue(forKey: account.id) else { continue }
            if let name = names[account.id] {
                editor.title = "Edit Account · " + name
            } else {
                let name = hidden ? account.provider.displayName : account.label
                editor.title = "Edit Paused Account · Row \(account.sortOrder + 1) · \(name)"
            }
        }
        let removed = remaining.keys.compactMap { $0 }.sorted { $0.uuidString < $1.uuidString }
        for (index, id) in removed.enumerated() {
            remaining[id]?.title = "Removed Account · Draft \(index + 1)"
        }
    }

    func openAccountEditor(profile: AccountProfile?) {
        guard !engine.isDemoMode else { return }
        let key = profile?.id
        if let existing = editors[key] {
            refreshEditorTitles()
            present(existing)
            return
        }
        let view = AddEditAccountSheet(
            engine: engine, existingProfile: profile,
            onSave: { [weak self] _ in
                self?.editors[key]?.close()
                self?.showDashboard()
            },
            onSignIn: { [weak self] draft in self?.openSignInWindow(for: draft, editor: self?.editors[key]) },
            onCancel: { [weak self] in self?.editors[key]?.close() }
        )
        let window = makeWindow(profile == nil ? "Add Account" : "Edit Account", view: view)
        editors[key] = window
        refreshEditorTitles()
        present(window)
    }

    func openSignInWindow(for profile: AccountProfile, editor: NSWindow? = nil) {
        guard !engine.isDemoMode else { return }
        let id = profile.id
        if let existing = authorizations[id] {
            present(existing.sheetParent ?? existing)
            return
        }
        if profile.provider.usesLocalUsage {
            openAccountEditor(profile: profile)
            return
        }
        let view = AccountSignInView(
            engine: engine, profile: profile,
            onVerified: { [weak self, weak editor] _ in
                self?.dismissSignIn(id)
                editor?.close()
                self?.showDashboard()
            },
            onClose: { [weak self] in self?.dismissSignIn(id) }
        )
        let window = makeWindow("Sign In · \(profile.provider.displayName)", view: view)
        authorizations[id] = window
        if let editor {
            window.styleMask = [.titled]
            editor.beginSheet(window)
        } else {
            present(window)
        }
    }

    private func dismissSignIn(_ id: UUID) {
        guard let window = authorizations.removeValue(forKey: id) else { return }
        window.sheetParent?.endSheet(window)
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === settingsWindow { settingsWindow = nil }
        editors = editors.filter { $0.value !== window }
        authorizations = authorizations.filter { $0.value !== window }
        if window === discoveryWindow { discoveryWindow = nil }
    }
}
