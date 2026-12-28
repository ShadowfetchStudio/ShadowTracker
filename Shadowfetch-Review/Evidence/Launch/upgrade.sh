#!/bin/bash
# Run from the repository root with extracted published and candidate app paths.
set -euo pipefail
old="${1:?absolute path to 1.3.0 app}"
new="${2:?absolute path to 1.4.0 app}"
for app in "$old" "$new"; do
    [[ "$app" == /* ]]
    codesign --verify --strict "$app"
    test "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" = com.shadowfetch.shadowtracker
done
test "$(plutil -extract CFBundleVersion raw "$old/Contents/Info.plist")" = 4
test "$(plutil -extract CFBundleVersion raw "$new/Contents/Info.plist")" = 6
work=$(mktemp -d "$PWD/../../scratch/shadowtracker-upgrade.XXXXXXXX")
mkdir "$work/home" "$work/tmp"
for name in Preflight Smoke; do
    swiftc -I .build/debug -L .build/debug -lShadowTrackerCore "Shadowfetch-Review/Evidence/Launch/$name.swift" -o "$work/$name"
done
cd "$work"
export HOME="$PWD/home" CFFIXED_USER_HOME="$PWD/home" TMPDIR="$PWD/tmp"
./Preflight "$HOME"
store="$HOME/Library/Application Support/ShadowTracker"
./Smoke "$PWD" "$old" --upgrade
ditto "$store" backup
./Smoke "$PWD" "$new" --upgrade
cmp backup/accounts.json "$store/accounts.json"
mv "$store" upgraded
ditto backup "$store"
diff -qr backup "$store"
./Smoke "$PWD" "$old" --upgrade
cmp backup/accounts.json "$store/accounts.json"
echo "PASS paused profile 4 → 6 → restored 4"
