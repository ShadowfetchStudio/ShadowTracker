"""Check R8 source bindings in one unmodified synthetic benchmark run."""
import base64
import hashlib
import json
from pathlib import Path
import sys


root = Path(sys.argv[1])
stores = instances = 0
for count, cycles in [(12, 16), (48, 8)]:
    for pair in range(1, 7):
        for cycle in range(1, cycles + 1):
            folder = root / f"{count}-{pair}-candidate" / f"store-{cycle}"
            profiles = json.loads((folder / "accounts.json").read_bytes())
            history = json.loads((folder / "history_48h.json").read_bytes())
            cache = json.loads((folder / "snapshot_cache.json").read_bytes())["readings"]
            readings = {r["accountID"]: r for r in cache}
            assert len(profiles) == len(cache) == len(readings) == len(history) == count
            for profile in profiles:
                uid = profile["id"]
                source = profile["authSource"]
                assert source == {"customDirectory": {"path": str(folder / "empty")}}
                # These fixtures use ASCII paths. Match JSONEncoder's slash escaping.
                raw = json.dumps(source, sort_keys=True, separators=(",", ":")).replace("/", r"\/")
                expected = base64.b64encode(hashlib.sha256(raw.encode()).digest()).decode()
                assert readings[uid]["sourceFingerprint"] == expected
                assert readings[uid]["accountEmail"] == profile["accountIdentifier"]
                assert history[uid][-1]["seriesSource"] == expected
                instances += 1
            stores += 1
assert stores == 144 and instances == 3456
print(f"Verified R8 source bindings and fixture identity in {stores} stores ({instances} account instances)")
