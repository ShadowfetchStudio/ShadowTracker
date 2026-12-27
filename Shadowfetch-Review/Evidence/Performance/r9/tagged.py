"""Create one tagged fixture per shape and verify each matching input and output."""
import base64
import hashlib
import json
import time
from datetime import datetime, timezone
from pathlib import Path

FILES = ("settings.json", "accounts.json", "snapshot_cache.json", "history_48h.json")


def encode(obj):
    # Fixture paths are ASCII. Use Foundation's default slash escaping.
    return json.dumps(obj, sort_keys=True, separators=(",", ":")).replace("/", r"\/").encode()


def fingerprint(source):
    return base64.b64encode(hashlib.sha256(encode(source)).digest()).decode()


def iso(unix):
    return datetime.fromtimestamp(unix, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def timestamp(text):
    return datetime.fromisoformat(text.replace("Z", "+00:00")).timestamp()


def make_seed(folder, count, depth, bucket):
    """Retain the original runner's array cache, readable by all builds."""
    accounts = json.loads((folder / "accounts.json").read_bytes())
    cache = json.loads((folder / "snapshot_cache.json").read_bytes())
    history = json.loads((folder / "history_48h.json").read_bytes())
    assert len(accounts) == len(cache) == len(history) == count
    rows = {row["accountID"]: row for row in cache}
    # The final sample lies in the immediately preceding 20-minute bucket.
    last = bucket - 30
    for profile in accounts:
        uid = profile["id"]
        source = {"customDirectory": {"path": str(folder / "empty" / uid)}}
        profile["authSource"] = source
        tag = fingerprint(source)
        row = rows[uid]
        row["sourceFingerprint"] = tag
        row["fetchedAt"] = iso(last)
        row["windows"][0]["resetsAt"] = iso(last + 3600)
        series = history[uid]
        assert len(series) == depth
        for i, item in enumerate(reversed(series)):
            item["timestamp"] = iso(last - i * 1200)
        series[-1]["seriesSource"] = tag
    for file, data in [("accounts.json", accounts), ("snapshot_cache.json", cache),
                       ("history_48h.json", history)]:
        (folder / file).write_bytes(encode(data))
    seed = {name: (folder / name).read_bytes() for name in FILES}
    verify(folder, seed, depth, count, None)
    return seed


def populate(folder, seed):
    folder.mkdir()
    for name, data in seed.items():
        path = folder / name
        path.write_bytes(data)
        assert path.read_bytes() == data


def verify(folder, seed, depth, count, revision):
    """Recompute expected markers from each profile. Old builds discard unknown fields."""
    refreshed = revision is not None
    tagged = revision not in ("3dea6f5", "4c8e2c8")
    for name in ("accounts.json", "settings.json"):
        assert (folder / name).read_bytes() == seed[name]
    profiles = json.loads(seed["accounts.json"])
    original = json.loads(seed["history_48h.json"])
    history = json.loads((folder / "history_48h.json").read_bytes())
    cache = json.loads((folder / "snapshot_cache.json").read_bytes())
    if refreshed and revision != "3dea6f5":
        assert cache["format"] == 2
        cache = cache["readings"]
    assert isinstance(cache, list)
    rows = {item["accountID"]: item for item in cache}
    assert len(history) == len(rows) == len(cache) == len(profiles) == count
    assert set(rows) == set(history) == {p["id"] for p in profiles}
    assert len({fingerprint(p["authSource"]) for p in profiles}) == count
    for i, profile in enumerate(profiles):
        uid = profile["id"]
        assert uid == f"00000000-0000-4000-8000-{i:012d}"
        assert profile["accountIdentifier"] == f"fixture{i}@example.invalid"
        tag = fingerprint(profile["authSource"]) if tagged else None
        item = rows[uid]
        assert item["accountEmail"] == profile["accountIdentifier"]
        assert item.get("sourceFingerprint") == tag
        assert item["provider"] == "codex" and item["state"] == {"ok": {}}
        assert item["sourceLabel"] == "Fixture"
        expected = 42 if refreshed else 30
        assert item["windows"][0]["usedPercent"] == expected
        series = history[uid]
        assert len(series) == min(144, depth + int(refreshed))
        assert series[-1]["primaryUsedPercent"] == expected
        assert series[-1].get("seriesSource") == tag
        assert series[-1]["timestamp"] == item["fetchedAt"]
        assert all("seriesSource" not in sample for sample in series[:-1])
        if refreshed:
            prior = original[uid][-(len(series) - 1):]
            assert [x["timestamp"] for x in prior] == [x["timestamp"] for x in series[:-1]]
        else:
            assert all(timestamp(b["timestamp"]) - timestamp(a["timestamp"]) == 1200
                       for a, b in zip(series, series[1:]))
        assert all(sample["primaryUsedPercent"] == 30 for sample in series[:-1])


def cutoff_margin(seed):
    history = json.loads(seed["history_48h.json"])
    oldest = min(timestamp(series[0]["timestamp"]) for series in history.values())
    remaining = int(oldest + 48 * 3600 - time.time())
    assert remaining > 60, "Generate a new fixture after the 20-minute bucket rolls over"
    return remaining
