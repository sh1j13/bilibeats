<p align="center">
  <img src="packaging/desktop/io.github.sh1j13.BiliBeats.svg" width="112" height="112" alt="BiliBeats Icon" />
</p>

<h1 align="center">BiliBeats</h1>

<p align="center">
  <strong>Modern cross-platform desktop Bilibili music player with Floating Liquid Glass UI</strong>
</p>

<p align="center">
  English | <a href="README.zh-CN.md">简体中文</a>
</p>

---

**BiliBeats** (`io.github.sh1j13.BiliBeats`) is an open-source desktop Bilibili music player built for **Linux** and **macOS**, combining a **pure-Rust audio & protocol engine** (`symphonia` + `rubato` + `cpal` + `rustls`) with a **Flutter Floating Liquid Glass Islands** visual system inspired by modern desktop music apps.

## Highlights

- **Floating Liquid Glass Islands UI**: Translucent glass sidebar, floating search & utility capsules, bottom floating player island, glass queue drawer, and full-bleed lyrics stage with **Light & Dark** themes and three visual presets (**Immersive Ambient**, **Standard**, and zero-blur **Reduced Motion**).
- **Low-Footprint Pure-Rust Audio Engine**:
  - Native DASH fMP4 (`symphonia` AAC-LC & Hi-Res FLAC) decoding, high-precision `rubato` resampling, and direct `cpal` PipeWire / ALSA / CoreAudio output with automatic hot-plug device recovery.
  - Bounded **16 MiB HTTP Range sliding-window streaming** with zero OpenSSL runtime dependency (`rustls` only), **~232 MiB** steady Wayland RSS, and **~0.2%–0.4%** idle CPU.
- **3-Tier Synchronized Lyrics**:
  - Supports **YRC word-level karaoke sweep**, timestamped **LRC**, and plain lyrics with **±200 ms** fine timing offset, Bilibili CC subtitles, LRCLIB fallback, and dynamic album-cover ambient glow.
- **Rich Music Discovery & Library**:
  - **Discover**: Bilibili music charts, region picks, and infinite music roaming.
  - **Search**: Keyword search, direct `BV` / URL paste, multi-part (`P1..Pn`) episode picker, UP collections, and instant local library search.
  - **Library & Profile**: Local SQLite (`WAL`) Liked songs, Recent history, custom user playlists, remote Bilibili favorite folders import, listening stats, 7-day & time-of-day charts, and annual music tags.
- **Secure Session & Desktop Integration**:
  - QR Code login and SMS + Geetest login with strict credential redaction.
  - Credentials protected via **Freedesktop Secret Service** (`oo7`) on Linux and **`0600` AES-256-GCM** encrypted local vault on macOS / headless Linux.
  - Full **MPRIS 2.2** D-Bus integration (`org.mpris.MediaPlayer2.BiliBeats`) on Linux and desktop keyboard shortcuts.
  - Bilingual interface (**English** & **简体中文**).

---

## Installation

Download pre-built packages from [**GitHub Releases**](https://github.com/sh1j13/bilibeats/releases):

### Fedora / RHEL / openSUSE (`.rpm`)
```bash
sudo dnf install ./bilibeats-1.0.1-1.*.x86_64.rpm
```

### Ubuntu / Debian / Linux Mint (`.deb`)
Compatible with Ubuntu 22.04+, Ubuntu 24.04+, and Debian 12+:
```bash
sudo apt install ./bilibeats_1.0.1_amd64.deb
```

### Flatpak (Universal Linux)
```bash
flatpak install --user ./BiliBeats-1.0.1-x86_64.flatpak
flatpak run io.github.sh1j13.BiliBeats
```

### Linux Portable Tarball (`.tar.gz`)
```bash
tar -xzf bilibeats-1.0.1-linux-x86_64.tar.gz
cd bilibeats-1.0.1-linux-x86_64
./bilibeats
# Optional: install launcher & icon into ~/.local/share/applications
./install-user-desktop.sh
```

### macOS (Universal `arm64` + `x86_64` `.dmg`)
1. Open `BiliBeats-1.0.1-macos-universal.dmg` and drag **BiliBeats.app** to **Applications**.
2. Because BiliBeats is distributed as an open-source ad-hoc signed sideload package (outside the Mac App Store), clear the Gatekeeper quarantine attribute once before first launch:
   ```bash
   sudo xattr -cr /Applications/BiliBeats.app
   ```

---

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Space` | Play / Pause |
| `Ctrl + →` / `⌘ + →` | Next track |
| `Ctrl + ←` / `⌘ + ←` | Previous track |
| `→` / `←` | Seek `+5s` / `-5s` |
| `↑` / `↓` | Volume `+5%` / `-5%` |
| `Ctrl + F` / `⌘ + F` | Focus Search capsule |
| `Ctrl + L` / `⌘ + L` | Toggle Lyrics stage |

---

## Architecture

```text
bilibeats/
├── lib/                        # Flutter UI (Floating Liquid Glass Islands, Riverpod, EN/zh_CN l10n)
│   ├── app/                    # 8-layer floating shell & application bootstrap
│   ├── core/                   # FRB v2 Dart bindings, design tokens, theme & ARB localizations
│   ├── features/               # Discover, Search, Library, Lyrics, Profile, Auth, Settings
│   └── shared/                 # LiquidGlassSurface, AmbientGlassCanvas, GLSL shader, PlayerBar, QueueDrawer
├── rust/                       # Pure-Rust workspace (zero OpenSSL, edition 2024)
│   └── crates/
│       ├── core/               # Bilibili WBI/BUVID/QR/SMS API, SQLite WAL store, lyrics parser, credential vault
│       ├── engine/             # Bounded HTTP Range source, Symphonia decoder, Rubato, CPAL output, MPRIS 2.2
│       └── bridge/             # flutter_rust_bridge v2 FFI surface & Linux libgcc_eh unwind isolation
├── shaders/                    # Impeller/Skia GLSL fragment shader (fluid_glow.frag)
├── packaging/                  # RPM spec, Debian builder, Flatpak manifest, macOS DMG script, Desktop/AppStream
└── scripts/                    # Unified local Linux multi-format release packager
```

---

## Building from Source

### Prerequisites
- **Rust** `stable` (`1.100+`)
- **Flutter** `stable` (`3.50+`)
- **Linux system packages**:
  - **Fedora**: `sudo dnf install clang cmake ninja-build pkgconf-pkg-config gtk3-devel xz-devel alsa-lib-devel rpm-build desktop-file-utils libappstream-glib`
  - **Ubuntu / Debian**: `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev libasound2-dev desktop-file-utils appstream`
- **macOS**: Xcode 16+ & CocoaPods (`brew install cocoapods`)

### Run Tests & Build
```bash
# 1. Rust workspace lints & unit/integration tests
cd rust
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cd ..

# 2. Flutter static analysis & widget tests
flutter pub get
flutter analyze
flutter test

# 3. Package Linux releases (.tar.gz + .rpm / .deb / .flatpak + SHA256SUMS.txt)
bash scripts/package-linux.sh

# 4. Package macOS release (.dmg on macOS)
flutter build macos --release
bash packaging/macos/build-dmg.sh 1.0.1 universal
```

---

## Privacy & Disclaimer

- **Local-First Privacy**: BiliBeats contains **zero telemetry, analytics, or third-party tracking servers**. Your listening history, playlists, and encrypted session cookies stay strictly on your own device, communicating directly with Bilibili's official endpoints (and LRCLIB when fetching fallback lyrics).
- **Unofficial Project**: BiliBeats is an independent open-source client created for personal desktop music playback research and convenience. It is **not affiliated with, endorsed by, or sponsored by Bilibili Inc.** Please respect content creators' copyrights and Bilibili's Terms of Service.

## License

Released under the [MIT License](LICENSE).
