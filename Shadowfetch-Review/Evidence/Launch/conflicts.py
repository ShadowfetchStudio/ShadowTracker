"""Use a fresh workspace scratch child with the candidate app and Preflight binary."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import uuid

from verify_bundle import verify_bundle

if not __debug__:
    raise SystemExit('Assertions required')
root = Path(sys.argv[1]).resolve()
assert root.parent == Path('../../scratch').resolve()
app = root/'ShadowTracker.app'
subprocess.run(['codesign', '--verify', '--strict', app], check=True)
verify_bundle(app)
home = Path(tempfile.mkdtemp(dir=root))
env = dict(PATH='/usr/bin:/bin', HOME=str(home), CFFIXED_USER_HOME=str(home), TMPDIR=str(home))
subprocess.run([root/'Preflight', home, '--empty'], check=True, env=env)
store = home/'Library/Application Support/ShadowTracker'
store.mkdir(parents=True, mode=0o700)
rows = [dict(id=str(uuid.uuid4()).upper(), label=f'Fixture {i}', provider='claude',
             isEnabled=True, sortOrder=i, isPinnedToMenuBar=i==0,
             authSource={'customDirectory':{'path':str(home/str(i))}}) for i in range(2)]
accounts = store/'accounts.json'
original = json.dumps(rows).encode()
accounts.write_bytes(original)
(store/'settings.json').write_text(json.dumps(dict(forceDemoMode=False, groupingMode='byProvider',
    menuBarStyle='iconAndLowest', notifyOnRedZone=False, percentageMode='remaining',
    refreshIntervalSeconds=30, showDemoDataWhenEmpty=False, showSparklines=True)))
children = []
now = int(time.time()) - 180

def publish(i, offset, used):
    folder = home/str(i)
    folder.mkdir(exist_ok=True)
    data = dict(captured_at=now+offset, rate_limits={'five_hour':dict(
        used_percentage=used, resets_at=now+18000)})
    tmp = folder/'next'
    tmp.write_text(json.dumps(data))
    tmp.replace(folder/'shadowtracker-usage.json')

def launch():
    child = subprocess.Popen([app/'Contents/MacOS/ShadowTracker'], env=env, cwd=home,
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    children.append(child)
    time.sleep(2)
    assert all(c.poll() is None for c in children)

def stop():
    child = children.pop()
    assert child.poll() is None
    child.terminate()
    child.wait(timeout=5)

def verify(expected):
    assert accounts.read_bytes() == original
    cache = json.loads((store/'snapshot_cache.json').read_bytes())['readings']
    trends = json.loads((store/'history_48h.json').read_bytes())
    assert len(cache)==len(trends)==2
    for row,used in zip(rows,expected):
        reading, = [r for r in cache if r['accountID']==row['id']]
        point = trends[row['id']][-1]
        assert reading['windows'][0]['usedPercent']==used, (used,reading['windows'])
        assert point['primaryUsedPercent']==used and point['timestamp']==reading['fetchedAt']
    print('PASS cached and historical percentages', expected)

try:
    publish(0,0,14)
    publish(1,0,82)
    launch()
    verify([14,82])
    publish(0,60,28)
    launch()
    verify([28,82])
    stop()
    # The first process still holds 14. Give it a conflicting replay and a new sibling.
    publish(0,60,99)
    publish(1,90,68)
    deadline = time.monotonic()+48
    while time.monotonic()<deadline:
        assert children[0].poll() is None
        cached = json.loads((store/'snapshot_cache.json').read_bytes())['readings']
        if any(r['accountID']==rows[1]['id'] and r['windows'][0]['usedPercent']==68 for r in cached):
            break
        time.sleep(0.5)
    verify([28,68])
    stop()
    for _ in range(2):
        launch()
        verify([28,68])
        stop()
    publish(0,120,31)
    launch()
    verify([31,68])
    stop()
finally:
    for child in children:
        if child.poll() is None:
            child.kill()
            child.wait()
