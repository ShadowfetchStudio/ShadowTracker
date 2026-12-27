"""CB22. Run from any directory with python3 -B run.py [path/to/build-app.sh]."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

repo = Path(__file__).resolve().parents[3]
source = Path(sys.argv[1]) if len(sys.argv) > 1 else repo / "Scripts/build-app.sh"
scratch = repo.parents[1] / "scratch"
started = time.monotonic()
cases = {"success": 0, "existing": 1, "sign-error": 9, "verify-error": 8,
         "late-dir": 1, "late-empty": 1, "late-file": 1, "late-symlink": 1}
failures = 0


def stub(name, body):
    tool = tools / name
    tool.write_text("#!/bin/bash\nset -eu\n" + body)
    tool.chmod(0o700)


with tempfile.TemporaryDirectory(prefix="shadowtracker-cb22-", dir=scratch) as directory:
    root = Path(directory)
    scripts = root / "Test project/Scripts"
    tools = root / "tools"
    scripts.mkdir(parents=True)
    tools.mkdir()
    script = scripts / "build-app.sh"
    shutil.copyfile(source, script)
    (scripts / "claude-statusline.py").write_text("# fixture\n")
    print("build-app.sh SHA-256", hashlib.sha256(script.read_bytes()).hexdigest())
    print("Simulated build, icon creation and codesign. Real Swift publication, plist lint and filesystem.")
    stub("swift", """
case "$1" in
    build)
        mkdir -p .build/release
        printf candidate > .build/release/ShadowTracker
        chmod +x .build/release/ShadowTracker ;;
    */render-icon.swift) mkdir -p "$3" ;;
    *) exec "$REAL_SWIFT" "$@" ;;
esac
""")
    stub("iconutil", 'touch "$5"\n')
    stub("codesign", """
if [[ "$1" != --verify ]]; then
    if [[ "$SCENARIO" == sign-error ]]; then exit 9; fi
    exit 0
fi
# Another writer wins after preflight and immediately before verification returns.
case "$SCENARIO" in
    verify-error) exit 8 ;;
    late-dir) mkdir "$FINAL"; printf owner > "$FINAL/sentinel" ;;
    late-empty) mkdir "$FINAL" ;;
    late-file) printf owner > "$FINAL" ;;
    late-symlink) ln -s "$OTHER" "$FINAL" ;;
    *) exit 0 ;;
esac
stat -f %i "$FINAL" > "$INODE"
""")
    for mode in ("relative", "absolute"):
        for case, expected in cases.items():
            caller = root / mode / case
            other = caller / "Other bundle"
            other.mkdir(parents=True)
            (other / "sentinel").write_text("owner")
            dest = caller / "Output directory"
            final = dest / "ShadowTracker.app"
            inode = caller / "owner.inode"
            if case == "existing":
                final.mkdir(parents=True)
                (final / "sentinel").write_text("owner")
                inode.write_text(str(final.stat().st_ino))
            env = dict(os.environ, PATH=f"{tools}:{os.environ['PATH']}",
                       SHADOWTRACKER_DIST=dest.name if mode == "relative" else str(dest),
                       SCENARIO=case, OTHER=str(other), FINAL=str(final), INODE=str(inode),
                       REAL_SWIFT=shutil.which("swift"), TMPDIR=str(root))
            p = subprocess.run(["/bin/bash", script], cwd=caller, env=env,
                               text=True, capture_output=True, timeout=30)
            announced = "Built local ad hoc macOS app bundle:" in p.stdout
            nested = (final / "ShadowTracker.app").exists()
            clean = not list(dest.glob(".shadowtracker.*")) and not (scripts.parent / dest.name).exists()
            if case == "success":
                binary = final / "Contents/MacOS/ShadowTracker"
                intact = binary.is_file() and binary.read_text() == "candidate" and str(final) in p.stdout
            elif case.endswith("-error"):
                intact = not os.path.lexists(final)
            else:
                intact = (inode.exists() and os.path.lexists(final)
                          and final.lstat().st_ino == int(inode.read_text()))
                if case == "late-file":
                    intact = intact and final.is_file() and final.read_text() == "owner"
                elif case == "late-empty":
                    intact = intact and final.is_dir() and not list(final.iterdir())
                else:
                    intact = (intact and final.is_dir() and list(final.iterdir()) == [final / "sentinel"]
                              and (final / "sentinel").read_text() == "owner")
                    if case == "late-symlink":
                        intact = intact and final.is_symlink() and os.readlink(final) == str(other)
            ok = (p.returncode == expected and announced == (expected == 0)
                  and intact and clean and not nested)
            print("PASS" if ok else "FAIL", mode, case, f"exit={p.returncode}",
                  f"announced={announced} nested={nested} destination_ok={intact} clean={clean}")
            failures += int(not ok)
print(f"{2 * len(cases) - failures}/{2 * len(cases)} passed in {time.monotonic() - started:.3f} s")
sys.exit(int(failures > 0))
