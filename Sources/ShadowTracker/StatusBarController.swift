import AppKit
import Combine
import ShadowTrackerCore
import SwiftUI

/// Owns the macOS menu bar NSStatusItem, translucent NSPopover, right-click menu,
/// native Settings window, and Add/Edit account window.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let engine: UsageMonitorEngine
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var settingsWindow: NSWindow?
    private var accountSheetWindow: NSWindow?
    private var signInWindow: NSWindow?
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
        popover.animates = true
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
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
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
            self?.updateStatusItemVisuals()
        }
        .store(in: &cancellables)
    }

    private func observeSystemWake() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.engine.refreshAll(force: true)
            }
        }
    }

    // MARK: - Menu Bar Icon Rendering

    private func updateStatusItemVisuals() {
        guard let button = statusItem.button else { return }
        let summary = engine.menuBarSummary
        button.image = Self.renderGaugeTemplateImage(usedPercent: summary.usedPercent)

        if engine.settings.menuBarStyle == .iconOnly {
            button.title = ""
        } else if let label = summary.label {
            let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            button.attributedTitle = NSAttributedString(
                string: " \(label)",
                attributes: [.font: font]
            )
        } else {
            button.title = ""
        }
        button.toolTip = "ShadowTracker — Click to inspect AI account quotas"
    }

    /// Crisp 18x18pt Apple-native template gauge icon that adapts automatically to light/dark menu bars.
    private static func renderGaugeTemplateImage(usedPercent: Double) -> NSImage {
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

            // Active fill arc
            let clamped = min(max(usedPercent / 100.0, 0.04), 1.0)
            let activeSweep = totalSweep * CGFloat(clamped)
            let fill = NSBezierPath()
            fill.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: startAngle,
                endAngle: startAngle - activeSweep,
                clockwise: true
            )
            fill.lineWidth = 2.2
            fill.lineCapStyle = .round
            NSColor.labelColor.setStroke()
            fill.stroke()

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
        } else if let button = statusItem.button {
            engine.refreshIfStale(maxAge: 20)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Refresh Now", action: #selector(menuRefresh), keyEquivalent: "r").target = self
        menu.addItem(withTitle: "Scan Local Accounts", action: #selector(menuScan), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Add Account…", action: #selector(menuAddAccount), keyEquivalent: "n").target = self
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
        engine.scanLocalAccounts()
    }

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

    func openSettingsWindow() {
        if let existing = settingsWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hosting = NSHostingController(rootView: SettingsView(
            engine: engine,
            onSignInAccount: { [weak self] profile in
                self?.openSignInWindow(for: profile)
            }
        ))
        let window = NSWindow(contentViewController: hosting)
        window.title = "ShadowTracker Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.center()
        window.isReleasedWhenClosed = false
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func openAccountEditor(profile: AccountProfile?) {
        accountSheetWindow?.close()
        let view = AddEditAccountSheet(
            engine: engine,
            existingProfile: profile,
            onSave: { [weak self] saved in
                if profile == nil {
                    self?.engine.addProfile(saved)
                } else {
                    self?.engine.updateProfile(saved)
                }
                self?.accountSheetWindow?.close()
                self?.accountSheetWindow = nil
            },
            onSignIn: { [weak self] draft in
                self?.accountSheetWindow?.close()
                self?.accountSheetWindow = nil
                self?.openSignInWindow(for: draft)
            },
            onCancel: { [weak self] in
                self?.accountSheetWindow?.close()
                self?.accountSheetWindow = nil
            }
        )
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = profile == nil ? "Add AI Account" : "Edit Account"
        window.styleMask = [.titled, .closable]
        window.center()
        window.isReleasedWhenClosed = false
        accountSheetWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func openSignInWindow(for profile: AccountProfile) {
        signInWindow?.close()
        let view = AccountSignInView(
            engine: engine,
            profile: profile,
            onVerified: { _ in },
            onClose: { [weak self] in
                self?.signInWindow?.close()
                self?.signInWindow = nil
            }
        )
        let hosting = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hosting)
        window.title = "Sign In · \(profile.label)"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.center()
        window.isReleasedWhenClosed = false
        signInWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
