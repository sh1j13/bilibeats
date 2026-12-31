%global debug_package %{nil}
%global __strip /bin/true
%global app_id io.github.sh1j13.BiliBeats

Name:           bilibeats
Version:        1.0.1
Release:        1%{?dist}
Summary:        Modern Bilibili music player with Liquid Glass UI
License:        MIT
URL:            https://github.com/sh1j13/bilibeats
Source0:        https://github.com/sh1j13/bilibeats/releases/download/v%{version}/bilibeats-%{version}-linux-x86_64.tar.gz
ExclusiveArch:  x86_64

Requires:       gtk3
Requires:       alsa-lib
Requires:       hicolor-icon-theme

%description
BiliBeats is a modern cross-platform desktop Bilibili music player built with a
pure-Rust audio/protocol engine (Symphonia, Rubato, CPAL, Rustls) and a Flutter
Floating Liquid Glass UI. Supports Hi-Res FLAC / AAC DASH streaming, word-level
karaoke lyrics, local playlists, Secret Service credential encryption, and
MPRIS 2.2 media key integration.

%prep
%setup -q -n bilibeats-%{version}-linux-x86_64

%build
# Pre-built and pre-stripped binary release bundle (COPR / Fedora binary repack).

%install
install -d %{buildroot}%{_prefix}/lib/bilibeats
cp -a bilibeats lib data %{buildroot}%{_prefix}/lib/bilibeats/

install -d %{buildroot}%{_bindir}
cat > %{buildroot}%{_bindir}/bilibeats << 'EOF'
#!/usr/bin/env sh
exec /usr/lib/bilibeats/bilibeats "$@"
EOF
chmod 0755 %{buildroot}%{_bindir}/bilibeats

install -Dm0644 share/applications/%{app_id}.desktop \
    %{buildroot}%{_datadir}/applications/%{app_id}.desktop
install -Dm0644 share/icons/hicolor/scalable/apps/%{app_id}.svg \
    %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/%{app_id}.svg
for sz in 64 128 256 512; do
  install -Dm0644 share/icons/hicolor/${sz}x${sz}/apps/%{app_id}.png \
      %{buildroot}%{_datadir}/icons/hicolor/${sz}x${sz}/apps/%{app_id}.png
done
install -Dm0644 share/metainfo/%{app_id}.metainfo.xml \
    %{buildroot}%{_datadir}/metainfo/%{app_id}.metainfo.xml

%files
%license LICENSE
%doc README.md
%{_bindir}/bilibeats
%{_prefix}/lib/bilibeats
%{_datadir}/applications/%{app_id}.desktop
%{_datadir}/icons/hicolor/scalable/apps/%{app_id}.svg
%{_datadir}/icons/hicolor/*/apps/%{app_id}.png
%{_datadir}/metainfo/%{app_id}.metainfo.xml

%changelog
* Thu Dec 31 2026 sh1j13 <https://github.com/sh1j13> - 1.0.1-1
- Add queue clear confirmation dialog, search clear UX & rebuild fix, system accessibility support (high contrast, disable animations, macOS Reduce Transparency), adaptive macOS window sizing, and official toplist music_title/singer fields.

* Wed Dec 30 2026 sh1j13 <https://github.com/sh1j13> - 1.0.0-1
- Initial v1.0.0 release of BiliBeats with Floating Liquid Glass UI and pure-Rust audio engine.
