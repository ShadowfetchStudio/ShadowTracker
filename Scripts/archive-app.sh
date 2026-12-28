#!/usr/bin/env bash
# Pack a staged app. The default requires a stapled distribution build.
set -euo pipefail
cd "$(dirname "${1:?provide the path to ShadowTracker.app}")"
app="$(basename "$1")"
[[ "$app" == ShadowTracker.app && -d "$app" && ! -L "$app" ]]
case "${2:-release}" in
  release) suffix="" ;;
  --candidate) suffix="-candidate" ;;
  *) echo "Expected --candidate or release" >&2; exit 2 ;;
esac
stage=$(mktemp -d .archive.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
read_key() { plutil -extract "$2" raw "$1/Contents/Info.plist"; }
version=$(read_key "$app" CFBundleShortVersionString)
build=$(read_key "$app" CFBundleVersion)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[0-9]+$ ]]
name="ShadowTracker-$version-$build$suffix.zip"
verify_bundle() {
  codesign --verify --strict -R='identifier "com.shadowfetch.shadowtracker" and anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$1"
  [[ "$(read_key "$1" CFBundleShortVersionString)" == "$version" ]]
  [[ "$(read_key "$1" CFBundleVersion)" == "$build" ]]
  [[ -x "$1/Contents/MacOS/ShadowTracker" && -s "$1/Contents/Resources/claude-statusline.py" ]]
  if [[ -z "$suffix" ]]; then
    xcrun stapler validate "$1"
    spctl --assess --type execute --verbose "$1"
  fi
}
verify_bundle "$app"
ditto -c -k --keepParent "$app" "$stage/$name"
ditto -x -k "$stage/$name" "$stage/check"
verify_bundle "$stage/check/$app"
diff -qr "$app" "$stage/check/$app"
# An exclusive link prevents a second packager from overwriting this archive.
/bin/link "$stage/$name" "./$name"
shasum -a 256 "$name"
