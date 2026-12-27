#!/usr/bin/env bash
# Run from the project root after swift build. Pass an empty output folder.
set -euo pipefail
dest="${1:?choose a disposable destination}"
mkdir -p "$dest"
swiftc -DCANDIDATE -parse-as-library -I .build/debug -L .build/debug -lShadowTrackerCore \
  Sources/ShadowTracker/{Views,Utilities}/*.swift Shadowfetch-Review/Evidence/Review.swift -o "$dest/Review"
"$dest/Review" "$dest"
