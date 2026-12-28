"""Exercise the checked-out routing logic without linking a production app entry point."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile

here = Path(__file__).resolve().parent
repo = here.parents[2]
os.chdir(repo)
work = repo.parents[1] / 'scratch/shadowtracker-accessibility-1615'
work.mkdir(exist_ok=True)
out = Path(tempfile.mkdtemp(dir=work, prefix='routing-'))
env = dict(os.environ, HOME=str(out), CFFIXED_USER_HOME=str(out), TMPDIR=str(out))
controller = Path('Sources/ShadowTracker/StatusBarController.swift')
discovery = Path('Sources/ShadowTracker/Views/LocalAccountsView.swift')
core = Path('.build/debug/libShadowTrackerCore.a')
template = (here/'Routing.swift.in').relative_to(repo)
for path in [controller, discovery, core, template, Path(__file__).resolve().relative_to(repo)]:
    print(hashlib.sha256(path.read_bytes()).hexdigest(), path, sep='  ', flush=True)

def between(text, start, end):
    assert text.count(start) == text.count(end) == 1, 'Review extraction anchors'
    return text[text.index(start):text.index(end)]

source = controller.read_text()
fields = between(source, '    private var settingsWindow:', '    private var expiryTask:')
observer = between(source, '    private func observeEngine()', '    private func observeSystemWake()')
actions = source[source.index('    private func findAccounts()'):].rstrip()
assert actions.endswith('\n}') and 'func windowWillClose' in actions
routing = (fields + observer + actions[:-1]).replace('NSWindow', 'RecordedWindow')
assert all(route in routing for route in ['func openAccountEditor', 'func openSignInWindow', 'func dismissSignIn'])
view = discovery.read_text()
rescan, = re.findall(r'Button\("Scan Again"\)[^\n]*(?:\n[ \t]+\.[^\n]+)*', view)
disabled, = re.findall(r'\.disabled\((.*?)\)', rescan)
candidates = between(view, '    private var candidates:', '    var body: some View')
selection = between(view, '        let candidates = self.candidates', '        let scanning =')
state = between(view, '        let scanning =', '        VStack(alignment: .leading, spacing: 12)')
operation = view.split('        .task(id: scan) {\n')
assert len(operation) == 2 and operation[1].rstrip().endswith('        }\n    }\n}')
task = operation[1].rsplit('        }\n    }\n}', 1)[0]
generated = template.read_text()
for marker, contents in [('// ROUTING', routing), ('// SCAN_CANDIDATES', candidates),
                         ('// SCAN_STATE', state), ('// SCAN_SELECTION', selection),
                         ('// SCAN_TASK', task), ('/* SCAN_DISABLED */', disabled)]:
    assert generated.count(marker) == 1, marker
    generated = generated.replace(marker, contents)
# Only the report type is available to the fixture. No production scanner is extracted.
alias = 'typealias ScanReport = AccountDiscovery.ScanReport'
assert generated.count(alias) == 1
for forbidden in ['AppKit', 'NSApp', 'NSWindow', 'NSStatus', 'NSWorkspace', 'AccountDiscovery.', 'SMAppService',
                  'KeychainHelper', 'URLSession', 'Process()', 'openURL', 'SwiftUI']:
    assert forbidden not in generated.replace(alias, ''), 'Unexpected platform operation in excerpt: ' + forbidden

def execute(contents, name):
    file = out / (name + '.swift')
    file.write_text('// GENERATED OFFLINE EXCERPT\n' + contents)
    subprocess.run(['swiftc', '-parse-as-library', '-I', '.build/debug', '-L', '.build/debug',
                    '-lShadowTrackerCore', file, '-o', out / name], env=env, check=True, timeout=90)
    return subprocess.run([out / name, out / (name + '-profiles')], cwd=out, env=env,
                          capture_output=True, text=True, timeout=20)

normal = execute(generated, 'Routing')
print(normal.stdout, end='', flush=True)
if normal.returncode:
    raise SystemExit(normal.stderr or 'Routing test failed')
# Mutate only a second throwaway copy to reproduce routing all IDs to the first open draft.
needle = 'if let existing = editors[key]'
assert generated.count(needle) == 1
negative = execute(generated.replace(needle, 'if let existing = editors.values.first'), 'WrongEditor')
if negative.returncode != 1 or 'FAIL editor B receives requested profile ID' not in negative.stdout:
    raise SystemExit('Wrong-editor negative control did not fail as expected\n' + negative.stdout + negative.stderr)
print('PASS negative control rejected routing B to A (mutated scratch copy only)')

# Remove each success-path guard in isolation. A late result must fail the corresponding assertion.
guard = 'guard !Task.isCancelled, !engine.isDemoMode else { return }'
assert task.count(guard) == 2 and generated.count(guard) == 2
for name, reduced, expected in [
    ('IgnoreCancellation', 'guard !engine.isDemoMode else { return }', 'cancel ignores late scan result'),
    ('IgnorePreview', 'guard !Task.isCancelled else { return }', 'preview ignores late scan result'),
]:
    negative = execute(generated.replace(guard, reduced, 1), name)
    if negative.returncode != 1 or 'FAIL ' + expected not in negative.stdout:
        raise SystemExit(name + ' negative control failed\n' + negative.stdout + negative.stderr)
    print('PASS negative control detected missing guard in', name, '(mutated scratch copy only)')
