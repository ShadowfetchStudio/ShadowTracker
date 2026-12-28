from pathlib import Path
import subprocess,time,os
root=Path.cwd()
with open('observations.log','xb') as log,open('errors.log','xb') as errors:
    child=subprocess.Popen(['./Endurance'],stdout=log,stderr=errors,env={'PATH':'/usr/bin:/bin','HOME':str(root),'CFFIXED_USER_HOME':str(root),'TMPDIR':str(root)})
    Path('pid').write_text(str(child.pid))
    rc=child.wait()
    Path('exit').write_text(f'{rc} {time.time()}\n')
