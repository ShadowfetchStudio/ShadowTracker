#!/usr/bin/env python3
"""Opt-in Claude Code status line command for ShadowTracker.

Run with --directory /absolute/profile/path to isolate a second profile.
Append -- /absolute/path/to/formatter [args...] to preserve an existing
formatter. Its original input is forwarded in memory without using a shell.
"""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time


def quotas(raw, captured):
    try:
        data = json.loads(raw)
    except (ValueError, RecursionError):
        return {}
    limits = data.get("rate_limits") if isinstance(data, dict) else None
    if not isinstance(limits, dict):
        return {}
    result = {}
    for name in ("five_hour", "seven_day"):
        window = limits.get(name)
        if not isinstance(window, dict):
            continue
        used, reset = window.get("used_percentage"), window.get("resets_at")
        # JSON booleans are int subclasses in Python. Require actual numbers.
        if type(used) not in (int, float) or not 0 <= used <= 100:
            continue
        if type(reset) not in (int, float) or not captured < reset <= 253402300799:
            continue
        result[name] = {"used_percentage": used, "resets_at": reset}
    return result


def save(directory, captured, windows):
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    destination = directory / "shadowtracker-usage.json"
    # mkstemp creates a private file beside the destination, so the atomic
    # replacement is on the same filesystem and never follows a target link.
    fd, path = tempfile.mkstemp(prefix=".shadowtracker-", dir=directory)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as out:
            json.dump({"captured_at": captured, "rate_limits": windows}, out, allow_nan=False)
        os.replace(path, destination)
    finally:
        try:
            os.unlink(path)
        except FileNotFoundError:
            pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, default=Path.home() / ".claude")
    parser.add_argument("formatter", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    directory = args.directory.expanduser()
    if not directory.is_absolute():
        parser.error("Choose an absolute profile directory.")
    command = args.formatter
    if command:
        if len(command) < 2 or command[0] != "--" or not os.path.isabs(command[1]):
            parser.error("Use -- followed by the absolute path to your status line formatter.")
        command = command[1:]

    raw = sys.stdin.buffer.read()
    captured = int(time.time())
    windows = quotas(raw, captured)
    if windows:
        try:
            save(directory, captured, windows)
        except OSError:
            print("ShadowTracker could not update the usage file. Check folder access.", file=sys.stderr)

    if command:
        try:
            return subprocess.run(command, input=raw, check=False).returncode
        except OSError:
            print("Could not start the configured status line formatter.", file=sys.stderr)
            return 1

    labels = {"five_hour": "5h", "seven_day": "7d"}
    parts = [f"{labels[key]} {entry['used_percentage']:g}% used" for key, entry in windows.items()]
    print(" · ".join(parts) or "Claude Code")
    return 0


if __name__ == "__main__":
    sys.exit(main())
