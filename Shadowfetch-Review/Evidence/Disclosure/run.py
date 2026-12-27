"""Build and host the checkout's dashboard offline. Optional argument is a frozen flat input directory."""
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
repo = here.parents[2]
work = repo.parents[1] / 'scratch/shadowtracker-accessibility-1615'
work.mkdir(exist_ok=True)
out = Path(tempfile.mkdtemp(dir=work, prefix='disclose-'))
frozen = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else None
if frozen:
    assert frozen.is_relative_to(work)
env = dict(os.environ, HOME=str(out), CFFIXED_USER_HOME=str(out), TMPDIR=str(out))
sources = repo / 'Sources/ShadowTracker'
library = frozen or repo / '.build/debug'
views = frozen or sources / 'Views'
theme = (frozen or sources / 'Utilities') / 'ProviderTheme.swift'
controls = [views / f'{view}.swift' for view in ['AccountCardView','PopoverDashboardView','PaceBarView','SparklineView']]
settings = views / 'SettingsView.swift'
harness = here / 'Disclosure.swift'
for file in controls + [theme,settings,library/'libShadowTrackerCore.a',harness,here/'run.py']:
    print(hashlib.sha256(file.read_bytes()).hexdigest(), file.name, sep='  ', flush=True)

# Suppress even login-item status lookup in this isolated Settings Display test.
stub = '''
private struct SMAppService {
    enum Status { case notRegistered, enabled, requiresApproval }
    static let mainApp = Self()
    let status = Status.notRegistered
    static func openSystemSettingsLoginItems() { fatalError("No external actions") }
    func register() throws { fatalError("No registration") }
    func unregister() throws { fatalError("No registration") }
}
'''
content = settings.read_text()
assert content.count('import ServiceManagement') == 1
offline = out / 'SettingsView.swift'
offline.write_text(content.replace('import ServiceManagement', '') + stub)
subprocess.run(['swiftc','-parse-as-library','-I',library,'-L',library,'-lShadowTrackerCore',
                *controls, theme, offline, harness, '-o', out/'Check'], env=env, cwd=out, check=True, timeout=90)
result = subprocess.run([out/'Check',out], env=env, cwd=out,timeout=35)
sys.exit(result.returncode)
