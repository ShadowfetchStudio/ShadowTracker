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
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let engine = UsageMonitorEngine()
        let controller = StatusBarController(engine: engine)
        self.engine = engine
        self.statusBarController = controller
        engine.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine?.stop()
    }
}
