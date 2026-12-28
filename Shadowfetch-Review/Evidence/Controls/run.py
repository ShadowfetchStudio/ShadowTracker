"""Rebuild isolated excerpts directly from the checkout. Run from this project with python3 -B."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile

src = Path(__file__).resolve().parent
repo = src.parents[2]
os.chdir(repo)
work = repo.parents[1] / 'scratch/shadowtracker-accessibility-1615'
work.mkdir(exist_ok=True)
out = Path(tempfile.mkdtemp(dir=work, prefix='controls-'))
env = dict(os.environ, HOME=str(out), CFFIXED_USER_HOME=str(out), TMPDIR=str(out))
status = Path('Sources/ShadowTracker/StatusBarController.swift')
settings = Path('Sources/ShadowTracker/Views/SettingsView.swift')
dashboard = Path('Sources/ShadowTracker/Views/PopoverDashboardView.swift')
theme = Path('Sources/ShadowTracker/Utilities/ProviderTheme.swift')
core = Path('.build/debug/libShadowTrackerCore.a')
cards = [settings.parent / f'{view}.swift' for view in ['AccountCardView', 'PaceBarView', 'SparklineView']]
harness = (src / 'Controls.swift').relative_to(repo)
for file in [status, settings, dashboard, theme, *cards, core, harness, Path(__file__).resolve().relative_to(repo)]:
    print(hashlib.sha256(file.read_bytes()).hexdigest(), file, sep="  ", flush=True)

def between(text, first, last):
    assert text.count(first) == text.count(last) == 1, 'Review extraction anchors after a source change'
    return text[text.index(first):text.index(last)]

render = between(status.read_text(), '    private func updateStatusItemVisuals()', '    // MARK: - Actions')
assert 'NSStatusBar' not in render and 'renderGaugeTemplateImage' in render
login_stub = '''
private struct SMAppService {
    enum Status { case notRegistered, enabled, requiresApproval }
    static let mainApp = Self()
    let status = Status.notRegistered
    static func openSystemSettingsLoginItems() { fatalError("No external actions") }
    func register() throws { fatalError("No registration") }
    func unregister() throws { fatalError("No registration") }
}
'''
source = settings.read_text()
assert source.count('import ServiceManagement') == 1
source = source.replace('import ServiceManagement', '')
alert = between(source, '        ), presenting: removal) { account in', '    private var general:')
buttons, message = alert.split('        } message: { account in')
buttons = buttons.split('\n', 1)[1]
message = message.rsplit('        }', 1)[0]
assert 'Button("Cancel"' in buttons and 'engine.deleteProfile' in buttons and 'Text("Row ' in message
intent = '''
// Same SwiftUI message and button bodies in a stack, never a presented modal.
struct InlineRemoval: View {
    let engine: UsageMonitorEngine
    let account: AccountProfile
    var body: some View {
        VStack {
''' + message + buttons + '''
        }.frame(width: 420).padding()
    }
}
'''
detached = '''
@MainActor final class DetachedGauge {
    @MainActor struct Item { let button: NSButton? = NSButton(frame: NSRect(x: 0, y: 0, width: 120, height: 26)) }
    let statusItem = Item()
    let engine: UsageMonitorEngine
    var expiryTask: Task<Void, Never>?
    init(_ engine: UsageMonitorEngine) { self.engine = engine }
    func render() -> NSButton {
        updateStatusItemVisuals()
        expiryTask?.cancel()
        return statusItem.button!
    }
''' + render + '\n}\n'
menu = between(status.read_text(), '        let menu = NSMenu()', '        statusItem.menu = menu')
detached += '''
@MainActor final class DetachedMenu: NSObject {
    let engine: UsageMonitorEngine
    init(_ engine: UsageMonitorEngine) { self.engine = engine }
    @objc func exitPreview() {}
    @objc func menuRefresh() {}
    @objc func menuScan() {}
    @objc func menuAddAccount() {}
    @objc func menuOpenSettings() {}
    @objc func menuQuit() {}
    func makeMenu() -> NSMenu {
''' + menu + '''
        return menu
    }
}
'''
notice = dashboard.read_text().split('struct StorageNotice: View {')
assert len(notice) == 2
generated = '// GENERATED, OFFSCREEN TEST ONLY\nimport AppKit\n' + source + login_stub + intent + detached + 'struct StorageNotice: View {' + notice[1]
assert 'import ServiceManagement' not in generated
excerpt = out / 'Generated.swift'
excerpt.write_text(generated)
subprocess.run(['swiftc','-parse-as-library','-I','.build/debug','-L','.build/debug','-lShadowTrackerCore',
                theme, *cards, excerpt, harness, '-o', out/'Check'], env=env, check=True)
print('Generated excerpts and disposable data under', out.relative_to(repo.parents[1]), flush=True)
subprocess.run([out/'Check',out], env=env, cwd=out, check=True, timeout=45)
