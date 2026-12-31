#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-1.0.1}"
ARCH="${2:-arm64}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT_DIR="$ROOT_DIR/dist"
RELEASE_DIR="$ROOT_DIR/build/macos/Build/Products/Release"

if [[ -d "$RELEASE_DIR/BiliBeats.app" ]]; then
  APP_BUNDLE="$RELEASE_DIR/BiliBeats.app"
elif [[ -d "$RELEASE_DIR/bilibeats.app" ]]; then
  mv "$RELEASE_DIR/bilibeats.app" "$RELEASE_DIR/BiliBeats.app"
  APP_BUNDLE="$RELEASE_DIR/BiliBeats.app"
else
  echo "Error: Could not find BiliBeats.app in $RELEASE_DIR" >&2
  exit 1
fi

echo "==> Ad-hoc signing BiliBeats.app..."
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -R "$APP_BUNDLE" "$STAGE_DIR/BiliBeats.app"
ln -s /Applications "$STAGE_DIR/Applications"

mkdir -p "$OUT_DIR"
DMG_PATH="$OUT_DIR/BiliBeats-${VERSION}-macos-${ARCH}.dmg"
rm -f "$DMG_PATH"

echo "==> Building $DMG_PATH..."
hdiutil create \
  -volname "BiliBeats" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "==> Created $DMG_PATH"
