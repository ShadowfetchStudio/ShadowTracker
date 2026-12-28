"""Run from workspace root. Supply scratch folder with control/.build/debug built at 3d8753d."""
from pathlib import Path
import os, sys, subprocess, time
base = Path(__file__).resolve().parent
sys.path.insert(0,str(base.parent / 'Performance/r10'))
from measure import REPO, WORK, OLD, SHAPES, seeds, trial, sha
from identity import mark, check
root = Path(sys.argv[1]).resolve()
env = dict(PATH=os.environ['PATH'], HOME=str(root/'home'), TMPDIR=str(root/'tmp'), CFFIXED_USER_HOME=str(root/'home'))
source = Path((WORK/'8cf78de-tagged.log').read_text().splitlines()[0])
manifest = (base.parent/'Performance/r15/identity.log').read_text()
out = root/'pairs'
out.mkdir()
programs = {}
for depth in (24,144):
    seed = source/f'{OLD}-{depth}'
    assert f'{OLD} {depth} executable {sha(seed)}' in manifest
    programs[OLD,depth] = seed
    bench = base.parent/'Performance'/('final/full' if depth==144 else '')/'Bench.swift'
    for rev, project in [('3d8753d',root/'control'),('69b0386',REPO)]:
        lib = project/'.build/debug'
        exe = out/f'{rev}-{depth}'
        subprocess.run(['swiftc','-parse-as-library','-I',lib,'-L',lib,'-lShadowTrackerCore',bench,'-o',exe],env=env,check=True)
        programs[rev,depth] = exe
        print(rev,depth,sha(lib/'libShadowTrackerCore.a'),sha(exe),flush=True)
margin = 1200 - time.time()%1200
if margin < 180:
    print('Waiting for next 20-minute sample boundary',round(margin),flush=True)
    time.sleep(margin+1)
fixtures = seeds(out,programs,env)
for seed in fixtures.values():
    mark(seed)
for depth in (144,24):
    trial(out,programs,env,fixtures,'3d8753d','69b0386',depth,str(depth))
    for n,cycles in SHAPES:
        for pair in range(1,7):
            for side in ('baseline','candidate'):
                for i in range(1,cycles+1):
                    check(out/str(depth)/f'{n}-{pair}-{side}'/f'store-{i}',n,True)
    print('Verified 288 post-refresh identities',flush=True)
