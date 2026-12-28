from pathlib import Path
import os, sys, subprocess, time
base = Path.cwd()/'projects/shadowtracker/Shadowfetch-Review/Evidence'
sys.path.insert(0,str(base/'Performance/r10'))
from measure import REPO, WORK, OLD, SHAPES, seeds, trial, sha
from identity import mark, check
root = Path(__file__).resolve().parent
env = dict(PATH=os.environ['PATH'], HOME=str(root/'home'), TMPDIR=str(root/'tmp'), CFFIXED_USER_HOME=str(root/'home'))
source = Path((WORK/'8cf78de-tagged.log').read_text().splitlines()[0])
assert source.parent==WORK
manifest = (base/'Performance/r15/identity.log').read_text()
out = root/'pairs'
out.mkdir()
programs = {}
for depth in (24,144):
    for name in (OLD,'4c8e2c8','86c73a2'):
        seed = source/f'{name}-{depth}'
        assert f'{name} {depth} executable {sha(seed)}' in manifest
        programs[name,depth] = seed
        print(name,depth,sha(seed),flush=True)
    bench = base/'Performance'/('final/full' if depth==144 else '')/'Bench.swift'
    lib = REPO/'.build/debug'
    exe = out/f'69b0386-{depth}'
    assert sha(lib/'libShadowTrackerCore.a') in (base/'Evolution/pairs.log').read_text()
    subprocess.run(['swiftc','-parse-as-library','-I',lib,'-L',lib,'-lShadowTrackerCore',bench,'-o',exe],env=env,check=True)
    programs['69b0386',depth] = exe
    print('69b0386',depth,sha(lib/'libShadowTrackerCore.a'),sha(exe),flush=True)
fixtures = seeds(out,programs,env)
for seed in fixtures.values():
    mark(seed)
for idx in (1,2,3):
 for depth in (144,24):
  for control in (('86c73a2','4c8e2c8') if idx%2 else ('4c8e2c8','86c73a2')):
    label=f'{idx}-{depth}-{control}'
    trial(out,programs,env,fixtures,control,'69b0386',depth,label)
    for n,cycles in SHAPES:
        for pair in range(1,7):
            for side in ('baseline','candidate'):
                for i in range(1,cycles+1):
                    check(out/label/f'{n}-{pair}-{side}'/f'store-{i}',n,side=='candidate' or control=='86c73a2')
    print('Verified 288 post-refresh identities',flush=True)
