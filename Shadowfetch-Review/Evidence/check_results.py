"""Audit the archived 1f4a040 receipts. This never runs an app or changes a store."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re

evidence = Path(__file__).resolve().parent
reports = evidence.parent
logs = evidence / "r11"
matrix = (reports / "14-TEST-MATRIX.md").read_text()
cases = re.findall(r"\| X(\d+) \| \[?(\w+)(?:\]\([^)]+\))? \| `(test\w+)`", matrix)
assert sorted(int(row) for row, _, _ in cases) == list(range(1, 214))
expected = Counter((suite, test) for _, suite, test in cases)
assert len(expected) == 213
for build in ("debug", "release", "thread", "address"):
    output = (logs / (build + ".log")).read_text()
    passed = re.findall(r"Test Case '-\[ShadowTrackerTests\.(\w+) (test\w+)\]' passed", output)
    assert Counter(passed) == expected, (build, expected - Counter(passed), Counter(passed) - expected)
    assert "Executed 213 tests, with 0 failures" in output
    assert "warning:" not in output and "error:" not in output
    print(build, len(passed), "matched to the test matrix")

for name, count in [("ax", 40), ("controls", 56), ("windows", 81), ("discovery", 15), ("disclosure", 24)]:
    log = (logs / (name + ".log")).read_text()
    assert f"Checks {count} failures 0" in log
    assert log.count("PASS negative control") == (3 if name == "windows" else 0)
assert "Summary 71 of 71 passed, 0 failed" in (logs / "retry.log").read_text()
assert "Cases 8 failures 0" in (logs / "credit.log").read_text()
for condition in ("absent", "present"):
    assert f"{condition} checks 4 failures 0" in (logs / "helper.log").read_text()
assert "16/16 passed" in (logs / "packaging-race.log").read_text()
assert "Build complete!" in (logs / "clean-release.log").read_text()
assert "AXIsProcessTrusted false" in (logs / "assistive.log").read_text()
assert len(list((logs / "screens").glob("*.png"))) == 26
print("Hosted checks, package race outcomes, render count and lack of system assistive access confirmed")

package = (logs / "package.log").read_text()
digest = re.search(r"(?m)^([0-9a-f]{64})  dist/ShadowTracker.app/Contents/MacOS/ShadowTracker$", package)[1]
assert "Signature=adhoc" in package and "TeamIdentifier=not set" in package
assert "Shadowfetch-Review" not in package and ".ai-learning" not in package
for launch, count in [("launch", 3), ("first-use", 1)]:
    log = (logs / (launch + ".log")).read_text()
    assert digest in log
    assert log.count("graceful true exit 0 unchanged profiles true no usage files true") == count
print("Both launch logs match the ad hoc package receipt", digest)

for manifest in sorted((evidence / "Performance").rglob("SHA256SUMS")):
    files = manifest.read_text().splitlines()
    for line in files:
        digest, name = line.split("  ", 1)
        path = (manifest.parent / name).resolve()
        assert evidence in path.parents
        assert sha256(path.read_bytes()).hexdigest() == digest, name
    print(manifest.parent.name, len(files), "benchmark files matched")

# The build may be absent or rebuilt. Compare the archive identity across runs,
# and compare every source and harness file directly with the reviewed tree.
repo = reports.parent
libraries = []
checked = 0
for name, folder in [
    ("ax", "Accessibility"), ("controls", "Controls"), ("windows", "Windows"),
    ("disclosure", "Disclosure"), ("discovery", "Discovery"), ("retry", "Retry"),
    ("helper", "Helper"), ("credit", "CreditLayout"),
]:
    rows = re.findall(r"^([0-9a-f]{64}) +(\S+)$", (logs / (name + ".log")).read_text(), re.M)
    assert rows, name
    for digest, rel in rows:
        if rel.endswith("libShadowTrackerCore.a"):
            libraries.append(digest)
            continue
        path = repo / rel
        if not path.is_file():
            path = evidence / folder / rel
        if not path.is_file():
            path, = (repo / "Sources").rglob(rel)
        assert repo in path.resolve().parents and sha256(path.read_bytes()).hexdigest() == digest, path
        checked += 1
assert len(libraries) == 8 and len(set(libraries)) == 1
print(checked, "source and harness hashes matched, all eight receipts used the same debug core")
