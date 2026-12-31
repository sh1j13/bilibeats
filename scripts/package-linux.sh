#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

VERSION="${1:-$(awk '/^version:/ {split($2, a, "+"); print a[1]}' pubspec.yaml)}"
APP_ID="io.github.sh1j13.BiliBeats"
DIST_DIR="$ROOT_DIR/dist"
BUNDLE_DIR="$ROOT_DIR/build/linux/x64/release/bundle"
ARCHIVE_NAME="bilibeats-${VERSION}-linux-x86_64"

echo "==> [1/6] Validating desktop & AppStream metadata..."
if command -v desktop-file-validate >/dev/null 2>&1; then
  desktop-file-validate "packaging/desktop/${APP_ID}.desktop"
fi
if command -v appstreamcli >/dev/null 2>&1; then
  appstreamcli validate --no-net "packaging/desktop/${APP_ID}.metainfo.xml"
fi

echo "==> [2/6] Building stripped Linux x86_64 release bundle (v${VERSION})..."
flutter build linux --release

strip --strip-unneeded "$BUNDLE_DIR/bilibeats"
find "$BUNDLE_DIR/lib" -maxdepth 1 -type f -name '*.so*' -exec strip --strip-unneeded {} +

echo "==> [3/6] Verifying binary hygiene (0 dynamic _Unwind_ & 0 OpenSSL)..."
BRIDGE_SO="$BUNDLE_DIR/lib/libbilibeats_bridge.so"
if nm -D "$BRIDGE_SO" | grep -q '_Unwind_'; then
  echo "FATAL: Exported dynamic _Unwind_ symbols found in $BRIDGE_SO!" >&2
  nm -D "$BRIDGE_SO" | grep '_Unwind_' >&2
  exit 1
fi
if ldd "$BRIDGE_SO" | grep -qi 'ssl\|crypto'; then
  echo "FATAL: OpenSSL dynamic dependency detected in $BRIDGE_SO!" >&2
  ldd "$BRIDGE_SO" >&2
  exit 1
fi
if grep -E '^name = "(openssl|openssl-sys|native-tls)"' rust/Cargo.lock >/dev/null; then
  echo "FATAL: Forbidden OpenSSL crate found in rust/Cargo.lock!" >&2
  exit 1
fi

echo "==> [4/6] Assembling portable Linux tarball..."
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

STAGE_DIR="$WORK_DIR/$ARCHIVE_NAME"
mkdir -p \
  "$STAGE_DIR/share/applications" \
  "$STAGE_DIR/share/icons/hicolor/scalable/apps" \
  "$STAGE_DIR/share/icons/hicolor/64x64/apps" \
  "$STAGE_DIR/share/icons/hicolor/128x128/apps" \
  "$STAGE_DIR/share/icons/hicolor/256x256/apps" \
  "$STAGE_DIR/share/icons/hicolor/512x512/apps" \
  "$STAGE_DIR/share/metainfo"

cp -a "$BUNDLE_DIR/bilibeats" "$BUNDLE_DIR/lib" "$BUNDLE_DIR/data" "$STAGE_DIR/"
install -m0644 "packaging/desktop/${APP_ID}.desktop" \
  "$STAGE_DIR/share/applications/${APP_ID}.desktop"
install -m0644 "packaging/desktop/${APP_ID}.svg" \
  "$STAGE_DIR/share/icons/hicolor/scalable/apps/${APP_ID}.svg"
for sz in 64 128 256 512; do
  install -m0644 "macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_${sz}.png" \
    "$STAGE_DIR/share/icons/hicolor/${sz}x${sz}/apps/${APP_ID}.png"
done
install -m0644 "packaging/desktop/${APP_ID}.metainfo.xml" \
  "$STAGE_DIR/share/metainfo/${APP_ID}.metainfo.xml"
install -m0644 LICENSE "$STAGE_DIR/LICENSE"
install -m0644 README.md "$STAGE_DIR/README.md"

cat > "$STAGE_DIR/install-user-desktop.sh" << 'EOF'
#!/usr/bin/env sh
set -eu
SELF_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
APP_ID="io.github.sh1j13.BiliBeats"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_HOME="$HOME/.local/bin"

mkdir -p \
  "$BIN_HOME" \
  "$DATA_HOME/applications" \
  "$DATA_HOME/icons/hicolor/scalable/apps" \
  "$DATA_HOME/icons/hicolor/256x256/apps" \
  "$DATA_HOME/metainfo"

ln -sf "$SELF_DIR/bilibeats" "$BIN_HOME/bilibeats"
sed "s|^Exec=bilibeats$|Exec=$SELF_DIR/bilibeats|" \
  "$SELF_DIR/share/applications/${APP_ID}.desktop" \
  > "$DATA_HOME/applications/${APP_ID}.desktop"
cp -f "$SELF_DIR/share/icons/hicolor/scalable/apps/${APP_ID}.svg" \
  "$DATA_HOME/icons/hicolor/scalable/apps/${APP_ID}.svg"
cp -f "$SELF_DIR/share/icons/hicolor/256x256/apps/${APP_ID}.png" \
  "$DATA_HOME/icons/hicolor/256x256/apps/${APP_ID}.png"
cp -f "$SELF_DIR/share/metainfo/${APP_ID}.metainfo.xml" \
  "$DATA_HOME/metainfo/${APP_ID}.metainfo.xml"
echo "Installed BiliBeats launcher to $DATA_HOME/applications/${APP_ID}.desktop"
EOF
chmod 0755 "$STAGE_DIR/install-user-desktop.sh"

TARBALL_PATH="$DIST_DIR/${ARCHIVE_NAME}.tar.gz"
tar -C "$WORK_DIR" -czf "$TARBALL_PATH" "$ARCHIVE_NAME"
echo "    Created $TARBALL_PATH"

echo "==> [5/6] Building native Linux distro packages..."
if command -v rpmbuild >/dev/null 2>&1; then
  echo "    -> Building Fedora/RHEL .rpm and .src.rpm..."
  RPM_TOP="$WORK_DIR/rpmbuild"
  mkdir -p "$RPM_TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
  cp "$TARBALL_PATH" "$RPM_TOP/SOURCES/"
  sed "s/^Version:.*/Version:        ${VERSION}/" packaging/rpm/bilibeats.spec \
    > "$RPM_TOP/SPECS/bilibeats.spec"
  rpmbuild \
    --define "_topdir $RPM_TOP" \
    --define "_tmppath /tmp" \
    -ba "$RPM_TOP/SPECS/bilibeats.spec"
  find "$RPM_TOP/RPMS" -type f -name '*.rpm' -exec cp -v {} "$DIST_DIR/" \;
  find "$RPM_TOP/SRPMS" -type f -name '*.src.rpm' -exec cp -v {} "$DIST_DIR/" \;
fi

if command -v dpkg-deb >/dev/null 2>&1; then
  echo "    -> Building Debian/Ubuntu .deb..."
  bash packaging/deb/build-deb.sh "$VERSION" "$STAGE_DIR" "$DIST_DIR"
fi

if command -v flatpak-builder >/dev/null 2>&1; then
  if flatpak info org.freedesktop.Sdk//24.08 >/dev/null 2>&1; then
    echo "    -> Building Flatpak single-file bundle..."
    FP_MANIFEST="$WORK_DIR/${APP_ID}.yml"
    sed -E "s|\.\./\.\./dist/bilibeats-[^/]+-linux-x86_64\.tar\.gz|${TARBALL_PATH}|" \
      "packaging/flatpak/${APP_ID}.yml" > "$FP_MANIFEST"
    if ! flatpak-builder \
      --force-clean \
      --disable-rofiles-fuse \
      --repo="$WORK_DIR/flatpak-repo" \
      "$WORK_DIR/flatpak-build" \
      "$FP_MANIFEST"; then
      echo "Flatpak build failed; dumping appstream compose report if present:" >&2
      find "$WORK_DIR/flatpak-build" -name '*appstream*' -o -name '*.json' -o -name '*.yaml' | xargs tail -n +1 >&2 || true
      exit 1
    fi
    flatpak build-bundle \
      "$WORK_DIR/flatpak-repo" \
      "$DIST_DIR/BiliBeats-${VERSION}-x86_64.flatpak" \
      "$APP_ID"
  else
    echo "    -> Skipping Flatpak bundle (org.freedesktop.Sdk//24.08 not installed locally)"
  fi
fi

echo "==> [6/6] Generating SHA256SUMS.txt..."
(
  cd "$DIST_DIR"
  rm -f SHA256SUMS.txt
  find . -maxdepth 1 -type f ! -name 'SHA256SUMS.txt' -printf '%f\n' | sort | xargs sha256sum > SHA256SUMS.txt
)
cat "$DIST_DIR/SHA256SUMS.txt"
