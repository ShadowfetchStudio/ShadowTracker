import AppKit
import ShadowTrackerCore

@main
@MainActor
final class ShadowTrackerAppDelegate: NSObject, NSApplicationDelegate {
    private var engine: UsageMonitorEngine?
    private var statusBarController: StatusBarController?

    static func main() {
        let app = NSApplication.shared
        let delegate = ShadowTrackerAppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let engine = UsageMonitorEngine()
        let controller = StatusBarController(engine: engine)
        self.engine = engine
        self.statusBarController = controller
        engine.start()
        if engine.profiles.isEmpty {
            Task { @MainActor in controller.showDashboard() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine?.stop()
    }
}
