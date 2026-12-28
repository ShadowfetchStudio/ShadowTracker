"""Audit the archived 8cf78de receipts. This never runs an app or changes a store."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re
import subprocess

evidence = Path(__file__).resolve().parent
reports = evidence.parent
logs = evidence / "r15"
matrix = (reports / "14-TEST-MATRIX.md").read_text()
cases = re.findall(r"\| X(\d+) \| \[?(\w+)(?:\]\([^)]+\))? \| `(test\w+)`", matrix)
assert sorted(int(row) for row, _, _ in cases) == list(range(1, 231))
expected = Counter((suite, test) for _, suite, test in cases)
assert len(expected) == 230
for build in ("debug", "release", "thread", "address"):
    output = (logs / (build + ".log")).read_text()
    passed = re.findall(r"Test Case '-\[ShadowTrackerTests\.(\w+) (test\w+)\]' passed", output)
    assert Counter(passed) == expected, (build, expected - Counter(passed), Counter(passed) - expected)
    assert "Executed 230 tests, with 0 failures" in output
    assert "warning:" not in output and "error:" not in output
    print(build, len(passed), "matched to the test matrix")

for name, count in [("ax", 44), ("controls", 56), ("windows", 81), ("discovery", 15), ("disclosure", 24)]:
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
def reviewed_digest(path):
    # The R15 receipts were archived at 57de7af. Never compare them with a
    # later working copy or silently accept changes to the frozen inputs.
    rel = path.resolve().relative_to(repo).as_posix()
    data = subprocess.check_output(["git", "show", "57de7af:" + rel], cwd=repo)
    return sha256(data).hexdigest()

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
        assert repo in path.resolve().parents and reviewed_digest(path) == digest, path
        checked += 1
assert len(libraries) == 8 and len(set(libraries)) == 1
print(checked, "source and harness hashes matched, all eight receipts used the same debug core")

assert "Checks 40 failures 11" in (logs / "ax-first.log").read_text()
assert "Executed 3 tests, with 38 failures" in (logs / "replay-before.log").read_text()
v2 = (logs / "v2.log").read_text()
assert "PASS 16 reset cases, 12 ordering cases, 24 offscreen checks and two interrupted-save journeys" in v2
assert v2.count("intentional interruption exit 27") == 2
assert "24 offscreen checks, 0 failures" in v2
for output, total in [(v2, 52), ((evidence / "r13" / "independent-edges.log").read_text(), 48)]:
    assert f"{total} cases {total * 5} observations 0 failed" in output
    cases = re.findall(r"^CASE (\S+) (true|false) (true|false) ", output, re.M)
    assert len(cases) == len(set(cases)) == total
    assert "FAIL " not in output
assert "24 offscreen checks, 0 failures" in (evidence / "r13" / "independent-hosted.log").read_text()
assert "Checks 40 failures 0" in (evidence / "r13" / "independent-dashboard.log").read_text()
assert "Executed 90 tests, with 0 failures" in (evidence / "r13" / "independent-verified.log").read_text()
v2inputs = re.findall(r"^([0-9a-f]{64}) +(\S+)$", v2, re.M)
assert len(v2inputs) == 1 + len(list((evidence / "V2").glob("*.swift"))) + len(list((evidence / "V2").glob("*.sh")))
for digest, rel in v2inputs:
    if rel.endswith("libShadowTrackerCore.a"):
        assert libraries[0] == digest
    else:
        path = (repo / rel).resolve()
        assert evidence in path.parents and reviewed_digest(path) == digest
print("V2 driver, debug archive, reset, replay, interrupted save and hosted results matched")
shutdown = "CLIShutdownTests testCooperativeCommandGetsTerminationBeforeEscalation]'"
assert shutdown + " failed" in (evidence / "r13" / "cli-interruption.log").read_text()
assert (evidence / "r13" / "cli-repeats.log").read_text().count(shutdown + " passed") == 20
print("One failed shutdown assertion preserved and 20 isolated passes matched")
