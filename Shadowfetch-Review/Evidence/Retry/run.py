"""Host only a synthetic rate-limit card. Optionally use a flat frozen source/debug module bundle."""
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
out = Path(tempfile.mkdtemp(dir=work, prefix='retry-'))
frozen = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else None
if frozen:
    assert frozen.is_relative_to(work)
env = dict(os.environ, HOME=str(out), CFFIXED_USER_HOME=str(out), TMPDIR=str(out))
sources = repo / 'Sources/ShadowTracker'
library = frozen or repo / '.build/debug'
views = frozen or sources / 'Views'
files = [views / f'{view}.swift' for view in ['AccountCardView', 'PaceBarView', 'SparklineView']]
files += [(frozen or sources / 'Utilities') / 'ProviderTheme.swift', here / 'Retry.swift']
for file in files + [library / 'libShadowTrackerCore.a', here / 'run.py']:
    print(hashlib.sha256(file.read_bytes()).hexdigest(), file.name, sep='  ', flush=True)
subprocess.run(['swiftc', '-parse-as-library', '-I', library, '-L', library, '-lShadowTrackerCore',
                *files, '-o', out/'Check'], env=env, cwd=out, check=True, timeout=90)
sys.exit(subprocess.run([out/'Check'], env=env, cwd=out, timeout=35).returncode)
