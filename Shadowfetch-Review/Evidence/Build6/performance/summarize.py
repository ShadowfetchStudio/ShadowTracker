from pathlib import Path
from statistics import median
import csv,sys
root=Path(__file__).resolve().parent
def val(rows, key):
    a,b=[median(float(r[key]) for r in rows if r['build']==s) for s in ['baseline','candidate']]
    return a,b,100*(b/a-1)
for control in ['86c73a2','4c8e2c8']:
 for depth in (144,24):
    groups=sorted((root/'pairs').glob(f'*-{depth}-{control}'))
    complete=[g for g in groups if (g/'run.log').exists() and 'Validated matching inputs' in (g/'run.log').read_text()]
    if not complete:continue
    for count in [12,48]:
        def load(name):
            return [[r for r in csv.DictReader((g/name).read_text().splitlines()) if int(r['accounts'])==count] for g in complete]
        stage=load('stages.csv')
        assert all(len(s)==(192 if count==12 else 96) for s in stage)
        processes=sum(load('process.csv'),[])
        assert len(processes)==12*len(complete)
        a,b,p=val(sum(stage,[]),'refresh_ns')
        each=[val(s,'refresh_ns')[2] for s in stage]
        omits=[val(sum(stage[:i]+stage[i+1:],[]),'refresh_ns')[2] for i in range(len(stage))] if len(stage)>1 else [p]
        rss=val(processes,'max_rss_bytes')
        cpu=[sum(float(r['user_s'])+float(r['sys_s']) for r in processes if r['build']==side) for side in ['baseline','candidate']]
        print(f'{control} {count}x{depth} groups={len(stage)} ms={a/1e6:.3f}->{b/1e6:.3f} delta={p:+.2f}% miss={sum(x>10 for x in each)} omission={min(omits):+.2f}..{max(omits):+.2f}% reopen={val(sum(stage,[]),"reopen_ns")[2]:+.2f}% CPU={cpu[0]:.2f}->{cpu[1]:.2f}s RSS={rss[0]/2**20:.2f}->{rss[1]/2**20:.2f} MiB individual={",".join(f"{x:.2f}" for x in each)}')
