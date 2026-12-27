#!/bin/bash
set -eu
root="$PWD"
export TMPDIR="$root/tmp"
dir="$root/scratch/shadowtracker-1615/cx-r12.replay"
for name in Reset12 Repeat12 Billing12; do
    swiftc -parse-as-library -I build/debug -L build/debug -lShadowTrackerCore "$name.swift" -o "$name"
done
(cd "$dir/reset" && "$root/Reset12") > reset.log
(cd "$dir/repeat" && "$root/Repeat12") > repeat.log
(
    cd "$dir/billing"
    for name in web cli; do
        "$root/Billing12" seed "$name"
        crashcode=0
        "$root/Billing12" crash "$name" || crashcode="$?"
        echo "$name intentional interruption exit $crashcode"
        test "$crashcode" -eq 27
        "$root/Billing12" read "$name"
        "$root/Billing12" read "$name"
        "$root/Billing12" seed "$name-control"
        "$root/Billing12" uninterrupted "$name-control"
    done
    "$root/Billing12" seed web-inactive
    "$root/Billing12" inactive web-inactive
) > billing.log
grep -c PASS reset.log
grep -c PASS repeat.log
cat billing.log
