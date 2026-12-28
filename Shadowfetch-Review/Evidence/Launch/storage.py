"""Run from the repo with an extracted app, compiled Preflight and an empty
32 MiB STFixture HFS+ scratch image mounted at WORK/volume. Never use a live home."""
import errno
import json
import os
from pathlib import Path
import plistlib
import subprocess
import sys
import tempfile
import time
import uuid

if not __debug__:
    raise SystemExit("Assertions required")
root = Path(sys.argv[1]).resolve()
volume = root / 'volume'
assert root.parent == Path('../../scratch').resolve() and not volume.is_symlink()
info = plistlib.loads(subprocess.check_output(['diskutil','info','-plist',volume]))
assert info['MountPoint'] == str(volume) and info['VolumeName'] == 'STFixture'
assert info['BusProtocol'] == 'Disk Image' and 0 < info['TotalSize'] <= 33554432 and volume.is_mount()
app = root / 'ShadowTracker.app/Contents'
subprocess.run(['codesign','--verify','--strict',app.parent],check=True)
assert plistlib.loads((app/'Info.plist').read_bytes())['CFBundleVersion'] == '6'
home = Path(tempfile.mkdtemp(dir=volume))
tmp = Path(tempfile.mkdtemp(dir=root))
env = dict(HOME=str(home),CFFIXED_USER_HOME=str(home),TMPDIR=str(tmp),PATH='/usr/bin:/bin')
subprocess.run([root/'Preflight',home,'--empty'],check=True,env=env)
store = home/'Library/Application Support/ShadowTracker'
store.mkdir(parents=True,mode=0o700)
profiles = [dict(provider='claude',id=str(uuid.uuid4()).upper(),label=f'Fixture {i}',
                 isEnabled=True,isPinnedToMenuBar=i==0,sortOrder=i,
                 authSource={'customDirectory':{'path':str(tmp/str(i))}}) for i in range(2)]
accounts = store/'accounts.json'
original = json.dumps(profiles).encode()
accounts.write_bytes(original)
cache = store/'snapshot_cache.json'
series = store/'history_48h.json'
children = []

def export(values):
    for i,used in enumerate(values):
        raw = dict(private_marker='omit-this',rate_limits={'five_hour':dict(
            used_percentage=used,resets_at=int(time.time())+18000)})
        folder = tmp/str(i)
        subprocess.run([sys.executable,'-B',app/'Resources/claude-statusline.py','--directory',folder],
                       input=json.dumps(raw).encode(),env=env,check=True)
        file = folder/'shadowtracker-usage.json'
        assert b'omit-this' not in file.read_bytes() and not file.stat().st_mode & 0o077

def launch():
    child = subprocess.Popen([app/'MacOS/ShadowTracker'],cwd=home,env=env,
                             stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    children.append(child)
    time.sleep(2)
    assert all(c.poll() is None for c in children)

def stop():
    while children:
        child = children.pop()
        assert child.poll() is None
        child.kill()
        assert child.wait(timeout=5) == -9

def verify(values):
    assert accounts.read_bytes() == original
    snapshots = json.loads(cache.read_bytes())['readings']
    trends = json.loads(series.read_bytes())
    assert len(snapshots)==len(trends)==2
    for p,used in zip(profiles,values):
        item, = [r for r in snapshots if r['accountID']==p['id']]
        assert item['windows'][0]['usedPercent']==used
        assert trends[p['id']][-1]['primaryUsedPercent']==used
    assert all(not f.stat().st_mode & 0o077 for f in (cache,series))

initial = [16,74]
next_values = [29,81]
filler = home/'filler'
try:
    export(initial)
    launch()
    verify(initial)
    stop()
    print('PASS two packaged helper exports and isolated readings')
    export(next_values)
    before = [f.read_bytes() for f in (cache,series)]
    assert volume.stat().st_dev == home.stat().st_dev != root.stat().st_dev
    with filler.open('xb',buffering=0) as stream:
        for block in (65536,4096,512):
            try:
                while stream.tell()<33554432:
                    assert stream.write(bytes(block))>0
            except OSError as error:
                assert error.errno == errno.ENOSPC
    assert os.statvfs(home).f_bavail==0
    for i in range(2):
        launch()
        stop()
        assert [f.read_bytes() for f in (cache,series)] == before
        verify(initial)
        print('PASS ENOSPC restart', i+1, 'preserved both files byte for byte')
    filler.unlink()
    launch()
    verify(next_values)
    launch()
    verify(next_values)
    stop()
    print('PASS recovery and two simultaneous processes with identical inputs')
    launch()
    verify(next_values)
    stop()
    print('PASS restart after forced termination')
    export([35,88])
    denied = tmp/'0/shadowtracker-usage.json'
    denied.chmod(0)
    try:
        try:
            denied.read_bytes()
            raise AssertionError('Expected a real input permission denial')
        except PermissionError as error:
            assert error.errno == errno.EACCES
        launch()
        saved = {r['accountID']:r for r in json.loads(cache.read_bytes())['readings']}
        blocked = saved[profiles[0]['id']]
        assert 'authRequired' in blocked['state'] and not blocked['windows']
        assert saved[profiles[1]['id']]['windows'][0]['usedPercent']==88
        assert json.loads(series.read_bytes())[profiles[0]['id']][-1]['primaryUsedPercent']==29
        print('PASS denied source hides balance, preserves trend and lets sibling advance')
    finally:
        denied.chmod(0o600)
    start = time.monotonic()
    while time.monotonic()-start < 80:
        assert children[0].poll() is None
        saved = {r['accountID']:r for r in json.loads(cache.read_bytes())['readings']}
        if saved[profiles[0]['id']]['windows']:
            break
        time.sleep(1)
    verify([35,88])
    print('PASS unattended refresh recovered both profiles after permission restoration',
          round(time.monotonic()-start,1), 'seconds')
    stop()
finally:
    for child in children:
        if child.poll() is None:
            child.kill()
            child.wait()
    filler.unlink(missing_ok=True)
