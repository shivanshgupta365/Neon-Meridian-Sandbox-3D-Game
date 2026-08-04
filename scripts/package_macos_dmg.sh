#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT_DIR="$ROOT_DIR/godot"
BUILD_DIR="$PROJECT_DIR/builds/macos"
APP_NAME="Neon Meridian"
VERSION="0.1.1"
APP_PATH="$BUILD_DIR/$APP_NAME.app"
DMG_PATH="$BUILD_DIR/$APP_NAME $VERSION.dmg"
STAGE_DIR=$(mktemp -d "${TMPDIR:-/tmp}/neon-meridian-dmg.XXXXXX")

cleanup() {
  rm -rf "$STAGE_DIR"
}
trap cleanup EXIT INT TERM

"$ROOT_DIR/scripts/test_native.sh"
godot --headless --path "$PROJECT_DIR" --quit-after 600
godot --headless --path "$PROJECT_DIR" --export-debug "macOS Apple Silicon"

test -d "$APP_PATH"
APP_ICON="$APP_PATH/Contents/Resources/icon.icns"
test -f "$APP_ICON"
plutil -extract CFBundleShortVersionString raw "$APP_PATH/Contents/Info.plist" | grep -qx "$VERSION"

mkdir -p "$STAGE_DIR/.background"
sips -s format png "$PROJECT_DIR/assets/branding/neon_horizon_dmg.svg" --out "$STAGE_DIR/.background/neon-horizon.png" >/dev/null
cp -R "$APP_PATH" "$STAGE_DIR/$APP_NAME.app"
ln -s /Applications "$STAGE_DIR/Applications"
cat > "$STAGE_DIR/Read Me.txt" <<'EOF'
Neon Meridian 0.1.1

Drag Neon Meridian to Applications.

This preview build is unsigned. If macOS blocks the first launch, Control-click
the app in Applications, choose Open, then confirm the launch prompt.
EOF

rm -f "$DMG_PATH"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE_DIR" -format UDZO -ov "$DMG_PATH" >/dev/null

MOUNT_LINE=$(hdiutil attach -readonly -nobrowse "$DMG_PATH" | tail -1)
MOUNT_POINT=$(printf '%s\n' "$MOUNT_LINE" | awk -F '\t' '{print $NF}')
test -d "$MOUNT_POINT/$APP_NAME.app"
test -L "$MOUNT_POINT/Applications"
test -f "$MOUNT_POINT/.background/neon-horizon.png"
hdiutil detach "$MOUNT_POINT" >/dev/null

printf '%s\n' "DMG: $DMG_PATH"
