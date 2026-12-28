#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="ShadowTracker"
DIST_DIR="${SHADOWTRACKER_DIST:-$ROOT/dist}"
mkdir -p "$DIST_DIR"
DIST_DIR="$(cd "$DIST_DIR" && pwd -P)"
FINAL_BUNDLE="$DIST_DIR/$APP_NAME.app"
if [[ -e "$FINAL_BUNDLE" || -L "$FINAL_BUNDLE" ]]; then
  echo "Set SHADOWTRACKER_DIST to an empty output directory to preserve the existing bundle." >&2
  exit 1
fi
STAGE="$(mktemp -d "$DIST_DIR/.shadowtracker.XXXXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
APP_BUNDLE="$STAGE/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

echo "Building $APP_NAME (release)..."
cd "$ROOT"
swift build -c release

BIN_PATH="$ROOT/.build/release/$APP_NAME"
if [[ ! -x "$BIN_PATH" ]]; then
  echo "Error: release binary not found at $BIN_PATH" >&2
  exit 1
fi

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"

# Generate AppIcon.icns from master artwork
ICONSET_TMP="$STAGE/AppIcon.iconset"
swift "$ROOT/Scripts/render-icon.swift" "$ROOT/Resources/AppIcon-source.jpg" "$ICONSET_TMP"
iconutil -c icns "$ICONSET_TMP" -o "$RESOURCES_DIR/AppIcon.icns"
cp "$ROOT/Scripts/claude-statusline.py" "$RESOURCES_DIR/"

cat > "$CONTENTS/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>ShadowTracker</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.shadowfetch.shadowtracker</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ShadowTracker</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.4.0</string>
    <key>CFBundleVersion</key>
    <string>7</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 ShadowfetchStudio. MIT License.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

plutil -lint "$CONTENTS/Info.plist"
if [[ -n "${SHADOWTRACKER_SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$SHADOWTRACKER_SIGN_IDENTITY" "$APP_BUNDLE"
  codesign --verify -R='anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$APP_BUNDLE"
else
  codesign --force --options runtime --sign - "$APP_BUNDLE"
fi
codesign --verify --strict --verbose=2 "$APP_BUNDLE"

# A second build can finish during signing. Publish the staged directory in
# one exclusive rename so an existing bundle cannot become its parent.
swift - "$APP_BUNDLE" "$FINAL_BUNDLE" <<'SWIFT'
import Darwin

let args = CommandLine.arguments
guard renamex_np(args[1], args[2], UInt32(RENAME_EXCL)) == 0 else {
    perror("Cannot publish ShadowTracker.app")
    exit(1)
}
SWIFT
if [[ -n "${SHADOWTRACKER_SIGN_IDENTITY:-}" ]]; then
  echo "Built Developer ID macOS app bundle: $FINAL_BUNDLE"
else
  echo "Built local ad hoc macOS app bundle: $FINAL_BUNDLE"
fi
