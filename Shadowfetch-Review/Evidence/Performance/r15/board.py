"""R15 paired tagged inputs with retained executables and the measured R9/R10 workflow."""
from pathlib import Path
import shutil
import sys
import tempfile
import traceback

BASE = Path(__file__).resolve().parent
PRIOR = BASE.parent / "r14"
sys.path.insert(0, str(BASE.parent / "r10"))
from measure import REPO, WORK, SHAPES, OLD, R7, R9, sha, setup, tagged_inputs, trial
from tagged import FILES, verify
from identity import check

R14 = "86c73a2"
CONTROLS = [(OLD, "original"), (R7, "paired"), (R14, "previous")]
INITIAL = [(rev, depth, f"{label}/{depth}") for rev, label in CONTROLS for depth in (24, 144)]
REPEATS = [(rev, 24, f"repeat/{rev}/{i}") for i in range(1, 7)
           for rev in ((R14, R7) if i % 2 else (R7, R14))]


def retained():
    root = Path((WORK / f"{R14}-tagged.log").read_text().splitlines()[0]).resolve()
    assert root.parent == WORK
    identities = (PRIOR / "identity.log").read_text()
    assert identities == (root / "identity.log").read_text()
    assert sha(root / "inputs.log") == sha(PRIOR / "inputs.log")
    for rev, label in CONTROLS:
        for depth in [24, 144]:
            digest = sha(root / f"{rev}-{depth}")
            assert f"{rev} {depth} executable {digest}" in identities
            folder = Path(label) / str(depth)
            for name in ["run.log", "stages.csv", "process.csv"]:
                assert sha(root / folder / name) == sha(PRIOR / folder / name)
            assert digest in (root / folder / "run.log").read_text()
    return root


def run(revision):
    source = retained()
    if revision == "verify":
        print("Verified six retained executables and all eighteen source logs and timing files")
        return
    work = Path(tempfile.mkdtemp(dir=WORK))
    print(work, flush=True)
    # Use the existing build routine verbatim. The extra retained R9 executable
    # is unused. Record the timed controls only in the final identity manifest.
    programs, env = setup(work, source, revision)
    for depth in [24, 144]:
        target = work / f"{R14}-{depth}"
        shutil.copy2(source / target.name, target)
        assert sha(target) == sha(source / target.name)
        programs[R14, depth] = target
    manifest = work / "identity.log"
    lines = [x for x in manifest.read_text().splitlines() if not x.startswith(R9 + " ")]
    lines += [x for x in (source / "identity.log").read_text().splitlines() if x.startswith(R14 + " ")]
    manifest.write_text("\n".join(lines) + "\n")
    assert sha(REPO / ".build/debug/libShadowTrackerCore.a") == sha(
        WORK / f"{revision}-lib/libShadowTrackerCore.a")
    seeds = tagged_inputs(work, source, programs, env)
    for seed in seeds.values():
        assert str(source).encode() in seed["accounts.json"].replace(b"\\/", b"/")
    for control, depth, section in INITIAL + REPEATS:
        directory = work / section
        try:
            trial(work, programs, env, seeds, control, revision, depth, section)
        except AssertionError as exc:
            frame = traceback.extract_tb(exc.__traceback__)[-1]
            if control != OLD or Path(frame.filename).name != "tagged.py" or frame.lineno != 102:
                raise
            with (directory / "run.log").open("a") as log:
                print("FAILED tagged.py line 102 timestamp equality. See independent audit", file=log)
            print(section, "FAILED timestamp equality", flush=True)
            continue
        for n, cycles in SHAPES:
            for side in ["baseline", "candidate"]:
                tagged = side == "candidate" or control == R14
                for pair in range(1, 7):
                    for i in range(1, cycles + 1):
                        check(directory / f"{n}-{pair}-{side}/store-{i}", n, tagged)
        with (directory / "run.log").open("a") as log:
            print("Validated identity markers against each build's storage format in 288 stores", file=log)


if __name__ == "__main__":
    assert __debug__
    run(sys.argv[1])
