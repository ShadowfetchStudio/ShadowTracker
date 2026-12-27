"""Compile offscreen Claude sheets and check helper guidance with and without the resource."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import sys

here = Path(__file__).resolve().parent
repo = here.parents[2]
scratch = repo.parents[1] / "scratch/shadowtracker-accessibility-1615"
scratch.mkdir(exist_ok=True)
base = Path(tempfile.mkdtemp(dir=scratch, prefix="helper.test."))
source = repo / "Sources/ShadowTracker"
sheet = source / "Views/AddEditAccountSheet.swift"
core = repo / ".build/debug"
if len(sys.argv) == 2:
    frozen = Path(sys.argv[1]).resolve()
    assert frozen.is_relative_to(scratch)
    sheet = frozen / "Before.swift"
    core = frozen
files = [source / "Utilities/ProviderTheme.swift", sheet, here / "Inspect.swift"]
for path in [*files, here / "run.py", core / "libShadowTrackerCore.a"]:
    print(hashlib.sha256(path.read_bytes()).hexdigest(), path.name, flush=True)
def env(path):
    return dict(os.environ, HOME=str(path), CFFIXED_USER_HOME=str(path), TMPDIR=str(path))
subprocess.run(["swiftc", "-parse-as-library", "-I", core, "-L", core, "-lShadowTrackerCore",
                *files, "-o", base / "Inspect"], check=True, cwd=base, env=env(base), timeout=90)
print("Scratch", base.relative_to(repo.parents[1]), flush=True)
outcomes = []
for mode in ["absent", "present"]:
    folder = base / ("helper." + mode)
    folder.mkdir()
    shutil.copy2(base / "Inspect", folder)
    if mode == "present":
        (folder / "claude-statusline.py").write_text("# Inert lookup fixture only\n")
    result = subprocess.run([folder / "Inspect", mode], cwd=folder, env=env(folder), timeout=25)
    outcomes.append(result.returncode)
sys.exit(0 if outcomes == [0, 0] else 1)
