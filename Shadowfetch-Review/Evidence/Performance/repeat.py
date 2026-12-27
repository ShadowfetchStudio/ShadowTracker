"""Repeat the short render-harness workload in balanced pairs without rendering."""
from pathlib import Path
import ast, hashlib, os, statistics, subprocess, tempfile

repo = Path(__file__).resolve().parents[3]
scratch = repo.parents[1] / "scratch" / "shadowtracker-1615"
stores = {"original": scratch / "before", "candidate": repo}
source = (Path(__file__).resolve().parent.parent / "Review.swift").read_text()
# Same setup and 11 synchronous waits. Stop just before preparing screenshots.
part, separator, _ = source.partition('        let demoDir = ')
assert separator
base = Path(tempfile.mkdtemp(dir=scratch))
env = dict(PATH=os.environ['PATH'], HOME=str(base), CFFIXED_USER_HOME=str(base), TMPDIR=str(base))
swift = base / "Measure.swift"
swift.write_text(part + "    }\n}\n")
print("Harness", hashlib.sha256(swift.read_bytes()).hexdigest())
for key, folder in stores.items():
    lib = folder / ".build/debug"
    print(key, hashlib.sha256((lib / "libShadowTrackerCore.a").read_bytes()).hexdigest())
    subprocess.run(["swiftc", "-parse-as-library", "-I", lib, "-L", lib, "-lShadowTrackerCore",
                    swift, "-o", base / key], env=env, check=True)
observed = {key: [] for key in stores}
for i in range(6):
    for key in (list(stores) if i % 2 == 0 else list(reversed(stores))):
        raw = subprocess.check_output([base / key, base], env=env, text=True)
        values = ast.literal_eval(raw.split(" ms ")[1].split(" median ")[0])
        assert len(values) == 11
        observed[key] += values
        print(i + 1, key, raw.strip())
for key, values in observed.items():
    print(key, len(values), "refreshes, median ms", statistics.median(values))
