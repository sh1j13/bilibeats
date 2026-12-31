<p align="center">
  <img src="packaging/desktop/io.github.sh1j13.BiliBeats.svg" width="112" height="112" alt="BiliBeats Icon" />
</p>

<h1 align="center">BiliBeats</h1>

<p align="center">
  <strong>采用悬浮液态玻璃（Floating Liquid Glass）设计的现代跨平台哔哩哔哩桌面音乐播放器</strong>
</p>

<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

---

**BiliBeats**（`io.github.sh1j13.BiliBeats`）是一款面向 **Linux** 多发行版与 **macOS** 的开源桌面端哔哩哔哩音乐播放器，底层采用 **纯 Rust 音频与协议引擎**（`symphonia` + `rubato` + `cpal` + `rustls`），上层基于 **Flutter 悬浮液态玻璃岛（Floating Liquid Glass Islands）** 构建现代流光音乐体验。

## 核心特性

- **悬浮液态玻璃岛（Floating Liquid Glass Islands）视觉体系**：
  - 悬浮圆角侧边栏、顶部搜索与状态胶囊、底部浮岛播放栏、液态玻璃队列抽屉与全幅流光歌词舞台，完整支持 **浅色 / 深色主题** 以及 **沉浸流光（Immersive）**、**标准（Standard）**、**低动态零模糊（Reduced）** 三档视觉性能预设。
- **高性能低占用纯 Rust 音频管线**：
  - 原生解码 Bilibili DASH fMP4（`symphonia` AAC-LC 与 **Hi-Res FLAC 无损音频**），结合 `rubato` 高精度重采样与 `cpal` PipeWire / ALSA / CoreAudio 直出，支持输出设备热插拔自动恢复。
  - **16 MiB 有界滑动窗口 HTTP Range 流式缓冲**，零 OpenSSL 依赖（纯 `rustls`），Wayland 稳态内存约 **232 MiB**，空闲 CPU 仅 **0.2%–0.4%**。
- **三层动态流光歌词引擎**：
  - 支持 **YRC 逐字扫光卡拉 OK 歌词**、**LRC 逐行同步歌词** 与纯文本歌词，提供 **±200 ms** 实时歌词微调，自动整合 B 站 CC 字幕与 LRCLIB 词库，并根据专辑封面实时提取环境流光配色。
- **完整的音乐发现与本地音乐库**：
  - **发现（Discover）**：B 站音乐热榜、音乐分区精选与无限音乐漫游。
  - **搜索（Search）**：关键词搜索、`BV` 号 / 视频链接直达解析、多 P 分集选集弹窗、UP 主合集浏览与本地曲库即时检索。
  - **音乐库与听歌档案（Library & Profile）**：本地 SQLite（`WAL` 模式）红心喜欢、最近播放、自建歌单、B 站远端收藏夹浏览与一键导入，以及累计听歌统计、近 7 天趋势、时段分布与年度听歌人格标签。
- **系统级凭据安全与桌面生态融合**：
  - 支持 **扫码登录** 与 **短信验证码 + 极验验证登录**，全链路日志敏感凭据自动脱敏。
  - Linux 优先存入系统密钥环 **Freedesktop Secret Service**（GNOME Keyring / KWallet），macOS 及无密钥环环境自动采用 **`0600` 权限 AES-256-GCM** 本地加密保险箱。
  - 原生支持 Linux **MPRIS 2.2** 桌面媒体控制（系统顶栏播放卡片、多媒体快捷键）以及 **中英双语** 实时切换。

---

## 下载与安装

前往 [**GitHub Releases**](https://github.com/sh1j13/bilibeats/releases) 下载对应系统的发行版安装包：

### Fedora / RHEL / openSUSE (`.rpm`)
```bash
sudo dnf install ./bilibeats-1.0.1-1.*.x86_64.rpm
```

### Ubuntu / Debian / Linux Mint (`.deb`)
同时兼容 Ubuntu 22.04+、Ubuntu 24.04+ 与 Debian 12+：
```bash
sudo apt install ./bilibeats_1.0.1_amd64.deb
```

### Flatpak（跨 Linux 发行版通用包）
```bash
flatpak install --user ./BiliBeats-1.0.1-x86_64.flatpak
flatpak run io.github.sh1j13.BiliBeats
```

### Linux 免安装便携版 (`.tar.gz`)
```bash
tar -xzf bilibeats-1.0.1-linux-x86_64.tar.gz
cd bilibeats-1.0.1-linux-x86_64
./bilibeats
# 可选：注册桌面启动器与图标到 ~/.local/share/applications
./install-user-desktop.sh
```

### macOS（Apple Silicon `arm64` + Intel `x86_64` 通用 `.dmg` 侧载安装）
1. 打开 `BiliBeats-1.0.1-macos-universal.dmg`，将 **BiliBeats.app** 拖入 **Applications（应用程序）**。
2. 由于 macOS 版本采用开源项目常见的 Ad-hoc 签名侧载分发（未上架 Mac App Store），首次打开如遇 Gatekeeper「无法验证开发者」提示，请在终端执行一次以下命令解除隔离属性：
   ```bash
   sudo xattr -cr /Applications/BiliBeats.app
   ```

---

## 键盘快捷键

| 快捷键 | 功能 |
| :--- | :--- |
| `Space`（空格） | 播放 / 暂停 |
| `Ctrl + →` / `⌘ + →` | 下一首 |
| `Ctrl + ←` / `⌘ + ←` | 上一首 |
| `→` / `←` | 快进 `+5s` / 快退 `-5s` |
| `↑` / `↓` | 音量 `+5%` / `-5%` |
| `Ctrl + F` / `⌘ + F` | 聚焦顶部搜索胶囊 |
| `Ctrl + L` / `⌘ + L` | 展开 / 收起全屏流光歌词 |

---

## 从源码构建与打包

### 环境依赖
- **Rust** `stable` (`1.100+`)
- **Flutter** `stable` (`3.50+`)
- **Linux 系统开发包**：
  - **Fedora**: `sudo dnf install clang cmake ninja-build pkgconf-pkg-config gtk3-devel xz-devel alsa-lib-devel rpm-build desktop-file-utils libappstream-glib`
  - **Ubuntu / Debian**: `sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev libasound2-dev desktop-file-utils appstream`
- **macOS**: Xcode 16+ 与 CocoaPods (`brew install cocoapods`)

### 测试与打包命令
```bash
# 1. 运行 Rust 静态检查与全量单元/集成测试
cd rust
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cd ..

# 2. 运行 Flutter 静态分析与组件测试
flutter pub get
flutter analyze
flutter test

# 3. 一键构建 Linux 多格式发行包 (.tar.gz + .rpm / .deb / .flatpak + SHA256SUMS.txt)
bash scripts/package-linux.sh

# 4. 构建 macOS Ad-hoc 签名镜像 (.dmg，在 macOS 上执行)
flutter build macos --release
bash packaging/macos/build-dmg.sh 1.0.1 universal
```

---

## 隐私说明与免责声明

- **本地优先与零遥测**：BiliBeats **不包含任何数据统计、遥测上报或第三方中转服务器**。所有播放历史、自建歌单与加密登录凭据均仅保存在您的本地设备中，客户端直接与哔哩哔哩官方接口（及歌词回退源 LRCLIB）通信。
- **非官方开源项目声明**：BiliBeats 是个人发起的独立开源桌面播放器项目，仅供学习交流与桌面听歌便利使用，**与哔哩哔哩（Bilibili Inc.）官方无任何隶属、合作或背书关系**。请尊重原创作者版权并遵守平台服务协议。

## 开源许可

本项目基于 [MIT License](LICENSE) 开源发布。
