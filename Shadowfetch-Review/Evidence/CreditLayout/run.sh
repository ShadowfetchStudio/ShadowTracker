#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
work="$(mktemp -d "$PWD/../../scratch/credit.XXXXXXXX")"
echo "Scratch output: $work" >&2
core="${1:-.build/debug}"
dashboard="${2:-Sources/ShadowTracker/Views/PopoverDashboardView.swift}"
shasum -a 256 "$dashboard" "$core/libShadowTrackerCore.a"
swiftc -parse-as-library -I "$core" -L "$core" -lShadowTrackerCore \
    Sources/ShadowTracker/Views/{AccountCardView,PaceBarView,SparklineView}.swift "$dashboard" \
    Sources/ShadowTracker/Utilities/ProviderTheme.swift Shadowfetch-Review/Evidence/CreditLayout/Inspect.swift -o "$work/Inspect"
cd "$work"
HOME="$PWD" CFFIXED_USER_HOME="$PWD" TMPDIR="$PWD" ./Inspect
