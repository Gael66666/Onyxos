#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${1:-}"
SOURCE_DIR="${2:-}"

if [[ -z "$ROOT" || ! -d "$ROOT/etc" || -z "$SOURCE_DIR" || ! -d "$SOURCE_DIR/assets" ]]; then
    printf 'Usage: %s target-root source-tree\n' "${0##*/}" >&2
    exit 2
fi

install -Dm644 "$SOURCE_DIR/config/os-release" "$ROOT/usr/lib/os-release"
ln -sfn ../usr/lib/os-release "$ROOT/etc/os-release"
printf 'OnyxOS release 3.2 (Onyx)\n' > "$ROOT/etc/onyxos-release"
ln -sfn onyxos-release "$ROOT/etc/system-release"
ln -sfn onyxos-release "$ROOT/etc/redhat-release"
printf 'OnyxOS 3.2 \\r (\\l)\n' > "$ROOT/etc/issue"
printf 'OnyxOS 3.2 \\r (\\l)\n' > "$ROOT/etc/issue.net"
printf 'Bienvenue sur OnyxOS 3.2 (Obsidian Matte & Electric Violet)\n' > "$ROOT/etc/motd"
if [[ -d "$ROOT/etc/motd.d" ]]; then
    find "$ROOT/etc/motd.d" -type f -delete
fi
printf 'onyxos\n' > "$ROOT/etc/hostname"
rm -f "$ROOT/etc/fedora-release" "$ROOT/usr/lib/fedora-release"
: > "$ROOT/etc/machine-id"
if [[ -d "$ROOT/var/lib/dbus" ]]; then
    rm -f "$ROOT/var/lib/dbus/machine-id"
    ln -s /etc/machine-id "$ROOT/var/lib/dbus/machine-id"
fi
if [[ -d "$ROOT/etc/ssh" ]]; then
    rm -f "$ROOT"/etc/ssh/ssh_host_*
fi

cat > "$ROOT/etc/locale.conf" <<'EOF'
LANG=fr_FR.UTF-8
LC_TIME=fr_FR.UTF-8
LC_MESSAGES=fr_FR.UTF-8
EOF
cat > "$ROOT/etc/vconsole.conf" <<'EOF'
KEYMAP=fr
FONT=eurlatgr
EOF
mkdir -p "$ROOT/etc/xdg/xdg-desktop-portal"
cat > "$ROOT/etc/xdg/kxkbrc" <<'EOF'
[Layout]
DisplayNames=
LayoutList=fr
Model=pc105
Options=
ResetOldOptions=false
ShowFlag=false
ShowLabel=true
ShowLayoutIndicator=true
ShowSingle=false
SwitchMode=Global
UseConfigFile=true
VariantList=
EOF
cat > "$ROOT/etc/xdg/xdg-desktop-portal/kde-portals.conf" <<'EOF'
[preferred]
default=kde
EOF
cat > "$ROOT/etc/xdg/kcm-about-distrorc" <<'EOF'
[General]
Name=OnyxOS
Version=3.2 (Plasma Edition)
LogoPath=/usr/share/pixmaps/onyxos-logo.svg
Website=https://gael66666.github.io/Onyxos/
EOF

install -Dm644 "$SOURCE_DIR/theme/OnyxDark.colors" \
    "$ROOT/usr/share/color-schemes/OnyxDark.colors"
install -Dm644 "$SOURCE_DIR/theme/OnyxKonsole.colorscheme" \
    "$ROOT/usr/share/konsole/OnyxKonsole.colorscheme"
install -Dm644 "$SOURCE_DIR/assets/onyxos-logo.svg" \
    "$ROOT/usr/share/pixmaps/onyxos-logo.svg"
install -Dm644 "$SOURCE_DIR/assets/onyxos-logo-transparent.png" \
    "$ROOT/usr/share/pixmaps/onyxos-logo.png"
install -Dm644 "$SOURCE_DIR/assets/onyxos-plymouth-logo.png" \
    "$ROOT/usr/share/pixmaps/onyxos-plymouth-logo.png"
install -Dm644 "$SOURCE_DIR/assets/wallpaper-1920x1080.png" \
    "$ROOT/usr/share/wallpapers/OnyxOS/contents/images/1920x1080.png"
install -Dm644 "$SOURCE_DIR/assets/wallpaper-3840x2160.png" \
    "$ROOT/usr/share/wallpapers/OnyxOS/contents/images/3840x2160.png"
cat > "$ROOT/usr/share/wallpapers/OnyxOS/metadata.json" <<'EOF'
{
  "KPlugin": {
    "Authors": [{"Name": "OnyxOS"}],
    "Id": "OnyxOS",
    "Name": "OnyxOS",
    "License": "CC-BY-SA-4.0"
  }
}
EOF
install -d "$ROOT/usr/share/plasma/desktoptheme"
cp -a "$SOURCE_DIR/assets/plasma/desktoptheme/OnyxTheme" \
    "$ROOT/usr/share/plasma/desktoptheme/"
install -d "$ROOT/usr/share/aurorae/themes"
cp -a "$SOURCE_DIR/assets/aurorae/OnyxAurorae" \
    "$ROOT/usr/share/aurorae/themes/"
install -d "$ROOT/usr/share/sddm/themes"
cp -a "$SOURCE_DIR/assets/sddm/onyxos" "$ROOT/usr/share/sddm/themes/"

mkdir -p "$ROOT/usr/share/icons/OnyxIcons"
cat > "$ROOT/usr/share/icons/OnyxIcons.index.tmp" <<'EOF'
[Icon Theme]
Name=OnyxIcons
Comment=OnyxOS icon theme
Inherits=Papirus-Dark,Papirus,breeze-dark,hicolor
Directories=scalable/places,48x48/places,64x64/places

[scalable/places]
Size=48
MinSize=16
MaxSize=512
Type=Scalable

[48x48/places]
Size=48
Type=Fixed

[64x64/places]
Size=64
Type=Fixed
EOF
mv "$ROOT/usr/share/icons/OnyxIcons.index.tmp" "$ROOT/usr/share/icons/OnyxIcons/index.theme"
if [[ -d "$SOURCE_DIR/assets/icons" ]]; then
    cp -a "$SOURCE_DIR/assets/icons/." "$ROOT/usr/share/icons/OnyxIcons/"
fi
for icon_name in start-here-kde start-here distributor-logo; do
    install -Dm644 "$SOURCE_DIR/assets/onyxos-logo.svg" \
        "$ROOT/usr/share/icons/OnyxIcons/scalable/places/${icon_name}.svg"
done

cat > "$ROOT/etc/xdg/kwinrc" <<'EOF'
[Plugins]
blurEnabled=false
contrastEnabled=false

[org.kde.kdecoration2]
library=org.kde.breeze
theme=Breeze
BorderSize=None
BorderSizeAuto=false

[NightColor]
Active=true
Mode=Location
LatitudeFixed=48.85
LongitudeFixed=2.35
EOF
cat > "$ROOT/etc/xdg/kdeglobals" <<'EOF'
[General]
ColorScheme=OnyxDark
AnimationDurationFactor=0.5

[KDE]
LookAndFeelPackage=org.onyxos.desktop
widgetStyle=Breeze

[Icons]
Theme=OnyxIcons

[Locale]
Language=fr_FR
Country=FR
EOF
cat > "$ROOT/etc/xdg/baloofilerc" <<'EOF'
[Basic Settings]
Indexing-Enabled=false
EOF
cat > "$ROOT/etc/xdg/kglobalshortcutsrc" <<'EOF'
[org.kde.dolphin.desktop]
_k_friendly_name=Dolphin
_launch=Meta+E,none,Dolphin

[org.kde.spectacle.desktop]
RectangularRegionScreenShot=Meta+Shift+S,Meta+Print,Capture Rectangular Region
_k_friendly_name=Spectacle

[plasmashell]
_k_friendly_name=Plasma
show-on-mouse-pos=Meta+V,Meta+V,Open Klipper at Mouse Position
EOF
cat > "$ROOT/usr/share/konsole/OnyxOS.profile" <<'EOF'
[Appearance]
ColorScheme=OnyxKonsole
Font=JetBrains Mono,11,-1,5,50,0,0,0,0,0

[General]
Name=OnyxOS
Parent=FALLBACK/

[Interaction Options]
AutoCopySelectedText=true
EOF
cat > "$ROOT/etc/xdg/konsolerc" <<'EOF'
[Desktop Entry]
DefaultProfile=OnyxOS.profile
EOF

LOOK_AND_FEEL="$ROOT/usr/share/plasma/look-and-feel/org.onyxos.desktop"
mkdir -p "$LOOK_AND_FEEL/contents/layouts"
cat > "$LOOK_AND_FEEL/metadata.json" <<'EOF'
{
  "KPackageStructure": "Plasma/LookAndFeel",
  "KPlugin": {
    "Authors": [{"Name": "OnyxOS Team"}],
    "Description": "OnyxOS 3.2 Obsidian Matte",
    "Id": "org.onyxos.desktop",
    "License": "GPLv2+",
    "Name": "OnyxOS"
  }
}
EOF
cat > "$LOOK_AND_FEEL/contents/defaults" <<'EOF'
[kdeglobals][KDE]
widgetStyle=Breeze

[kdeglobals][General]
ColorScheme=OnyxDark

[kdeglobals][Icons]
Theme=OnyxIcons

[plasmarc][Theme]
name=OnyxTheme

[Wallpaper]
Image=OnyxOS

[kwinrc][Plugins]
blurEnabled=false
contrastEnabled=false
EOF
cat > "$LOOK_AND_FEEL/contents/layouts/org.kde.plasma.desktop-layout.js" <<'EOF'
var desktopActivity = activities()[0];
var bottomPanel = new Panel;
bottomPanel.location = "bottom";
bottomPanel.height = 44;
bottomPanel.floating = true;

var launcher = bottomPanel.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "start-here-kde");
launcher.currentConfigGroup = ["Shortcuts"];
launcher.writeConfig("global", "Alt+F1");

bottomPanel.addWidget("org.kde.plasma.panelspacer");
var tasks = bottomPanel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:org.mozilla.firefox.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:org.kde.discover.desktop",
    "applications:systemsettings.desktop"
]);
bottomPanel.addWidget("org.kde.plasma.panelspacer");
bottomPanel.addWidget("org.kde.plasma.systemtray");
bottomPanel.addWidget("org.kde.plasma.keyboardlayout");

var clock = bottomPanel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", false);
clock.writeConfig("showSeconds", "Never");

desktopActivity.wallpaperPlugin = "org.kde.image";
desktopActivity.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
desktopActivity.writeConfig("Image", "file:///usr/share/wallpapers/OnyxOS/contents/images/1920x1080.png");
EOF
cat > "$ROOT/etc/xdg/plasmarc" <<'EOF'
[Theme]
name=OnyxTheme
EOF

mkdir -p "$ROOT/etc/sddm.conf.d"
cat > "$ROOT/etc/sddm.conf.d/10-onyxos.conf" <<'EOF'
[Theme]
Current=onyxos
CursorTheme=breeze_cursors

[Autologin]
User=liveuser
Session=plasmawayland
Relogin=false
EOF
mkdir -p "$ROOT/etc/plymouth" "$ROOT/usr/share/plymouth/themes"
cp -a "$SOURCE_DIR/assets/plymouth/onyxos" "$ROOT/usr/share/plymouth/themes/"
install -m0644 "$SOURCE_DIR/assets/onyxos-plymouth-logo.png" \
    "$ROOT/usr/share/plymouth/themes/onyxos/watermark.png"
cat > "$ROOT/etc/plymouth/plymouthd.conf" <<'EOF'
[Daemon]
Theme=onyxos
ShowDelay=0
EOF
plymouth-set-default-theme -R onyxos

mkdir -p "$ROOT/etc/systemd" "$ROOT/etc/sysctl.d" "$ROOT/etc/udev/rules.d"
cat > "$ROOT/etc/systemd/zram-generator.conf" <<'EOF'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
EOF
cat > "$ROOT/etc/sysctl.d/99-onyxos-performance.conf" <<'EOF'
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.core.rmem_default = 262144
net.core.wmem_default = 262144
EOF
cat > "$ROOT/etc/sysctl.d/99-onyxos-gaming.conf" <<'EOF'
vm.max_map_count = 2147483642
vm.vfs_cache_pressure = 50
vm.swappiness = 100
vm.page-cluster = 0
EOF
cat > "$ROOT/etc/udev/rules.d/60-onyxos-ioschedulers.rules" <<'EOF'
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}=="*none*", ATTR{queue/scheduler}="none"
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}=="*mq-deadline*", ATTR{queue/scheduler}="mq-deadline"
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}=="*bfq*", ATTR{queue/scheduler}="bfq"
EOF
cat > "$ROOT/etc/systemd/resolved.conf" <<'EOF'
[Resolve]
DNS=1.1.1.1#cloudflare-dns.com 9.9.9.9#dns.quad9.net
FallbackDNS=1.0.0.1 149.112.112.112
DNSOverTLS=opportunistic
EOF
mkdir -p "$ROOT/etc/bluetooth"
cat > "$ROOT/etc/bluetooth/main.conf" <<'EOF'
[General]
Name = OnyxOS

[Policy]
AutoEnable = true
EOF

install -Dm755 "$SOURCE_DIR/scripts/onyxos-hw-detect" \
    "$ROOT/usr/local/bin/onyxos-hw-detect"
install -Dm755 "$SOURCE_DIR/scripts/onyxos-gpu-setup" \
    "$ROOT/usr/local/bin/onyxos-gpu-setup"
install -Dm755 "$SOURCE_DIR/scripts/onyxos-exe-launch" \
    "$ROOT/usr/local/bin/onyxos-exe-launch"
install -Dm644 "$SOURCE_DIR/scripts/onyxos-wine-exe.desktop" \
    "$ROOT/usr/share/applications/wine-exe.desktop"
cat > "$ROOT/usr/local/bin/onyxos-winecfg" <<'EOF'
#!/usr/bin/bash
if [ -x /usr/bin/winecfg ]; then
    exec /usr/bin/winecfg "$@"
fi
if [ -x /usr/bin/wine64 ]; then
    exec /usr/bin/wine64 c:\\windows\\system32\\winecfg.exe "$@"
fi
exec /usr/bin/wine32 c:\\windows\\system32\\winecfg.exe "$@"
EOF
chmod 0755 "$ROOT/usr/local/bin/onyxos-winecfg"
if [[ -x "$ROOT/usr/bin/wine64" ]]; then
    alternatives --install "$ROOT/usr/bin/wine" wine "$ROOT/usr/bin/wine64" 60 >/dev/null
    alternatives --set wine "$ROOT/usr/bin/wine64" >/dev/null
elif [[ -x "$ROOT/usr/bin/wine32" ]]; then
    alternatives --install "$ROOT/usr/bin/wine" wine "$ROOT/usr/bin/wine32" 50 >/dev/null
    alternatives --set wine "$ROOT/usr/bin/wine32" >/dev/null
fi
install -Dm644 "$SOURCE_DIR/scripts/onyxos-hw-detect.service" \
    "$ROOT/usr/lib/systemd/system/onyxos-hw-detect.service"
mkdir -p "$ROOT/etc/systemd/system/multi-user.target.wants"
ln -sfn /usr/lib/systemd/system/onyxos-hw-detect.service \
    "$ROOT/etc/systemd/system/multi-user.target.wants/onyxos-hw-detect.service"
for service in abrtd.service abrt-journal-core.service abrt-oops.service \
    abrt-xorg.service abrt-vmcore.service; do
    ln -sfn /dev/null "$ROOT/etc/systemd/system/$service"
done

mkdir -p "$ROOT/etc/dnf/libdnf5-plugins/actions.d" "$ROOT/etc/yum.repos.d"
cat > "$ROOT/etc/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions" <<'EOF'
post_transaction::::/usr/local/bin/onyxos-rebrand-hook
EOF
cat > "$ROOT/usr/local/bin/onyxos-rebrand-hook" <<'EOF'
#!/bin/sh
OS_RELEASE=/usr/lib/os-release
if [ -f "$OS_RELEASE" ]; then
    sed -i \
        -e 's/^NAME=.*/NAME="OnyxOS"/' \
        -e 's/^PRETTY_NAME=.*/PRETTY_NAME="OnyxOS 3.2"/' \
        -e 's/^ID=.*/ID=onyxos/' \
        -e 's/^VERSION=.*/VERSION="3.2 (Onyx)"/' \
        -e 's/^VERSION_ID=.*/VERSION_ID=45/' \
        -e 's/^PLATFORM_ID=.*/PLATFORM_ID="platform:f45"/' \
        -e 's|^CPE_NAME=.*|CPE_NAME="cpe:/o:onyxos:onyxos:45"|' "$OS_RELEASE"
fi
rm -f /etc/fedora-release /usr/lib/fedora-release
[ -L /etc/os-release ] || ln -sfn ../usr/lib/os-release /etc/os-release
ln -sfn onyxos-release /etc/system-release
ln -sfn onyxos-release /etc/redhat-release
printf 'OnyxOS release 3.2 (Onyx)\n' > /etc/onyxos-release
if [ -f /usr/share/pixmaps/onyxos-logo.png ]; then
    cp -f /usr/share/pixmaps/onyxos-logo.png /usr/share/pixmaps/system-logo-white.png
fi
if [ -f /usr/share/pixmaps/onyxos-logo.svg ]; then
    [ -d /usr/share/cockpit/branding/fedora ] && \
        cp -f /usr/share/pixmaps/onyxos-logo.svg /usr/share/cockpit/branding/fedora/logo.svg
fi
exit 0
EOF
chmod 0755 "$ROOT/usr/local/bin/onyxos-rebrand-hook"
cat > "$ROOT/etc/yum.repos.d/onyxos.repo" <<'EOF'
[onyxos]
name=OnyxOS Updates (GitHub)
baseurl=https://gael66666.github.io/Onyxos/repo-updates/
enabled=1
skip_if_unavailable=True
gpgcheck=0
priority=90
EOF
cat > "$ROOT/usr/local/bin/onyxos-update" <<'EOF'
#!/bin/sh
exec sudo dnf upgrade --refresh -y "$@"
EOF
chmod 0755 "$ROOT/usr/local/bin/onyxos-update"

mkdir -p "$ROOT/usr/share/applications" "$ROOT/usr/share/mime/packages"
cat > "$ROOT/usr/share/mime/packages/wine-exe.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
  <mime-type type="application/x-ms-dos-executable">
    <comment>Programme Windows (.exe)</comment>
    <comment xml:lang="fr">Programme Windows (.exe)</comment>
    <glob pattern="*.exe"/>
    <glob pattern="*.EXE"/>
  </mime-type>
</mime-info>
EOF
cat > "$ROOT/usr/share/applications/winecfg.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Wine Configuration
Name[fr]=Configuration Wine
Exec=/usr/local/bin/onyxos-winecfg
Icon=wine
Categories=System;Emulator;Settings;
EOF
mkdir -p "$ROOT/etc/xdg"
cat > "$ROOT/etc/xdg/mimeapps.list" <<'EOF'
[Default Applications]
application/x-ms-dos-executable=wine-exe.desktop
application/x-msdos-program=wine-exe.desktop
EOF
mkdir -p "$ROOT/usr/lib64/firefox/browser/defaults/preferences"
cat > "$ROOT/usr/lib64/firefox/browser/defaults/preferences/onyxos.js" <<'EOF'
pref("distribution.id", "OnyxOS");
pref("distribution.version", "3.2");
pref("datareporting.healthreport.uploadEnabled", false);
pref("datareporting.policy.dataSubmissionEnabled", false);
pref("toolkit.telemetry.enabled", false);
pref("toolkit.telemetry.unified", false);
pref("toolkit.telemetry.archive.enabled", false);
pref("browser.discovery.enabled", false);
EOF

for image in \
    "$ROOT/usr/share/pixmaps/fedora-logo.png" \
    "$ROOT/usr/share/pixmaps/fedora-logo-small.png" \
    "$ROOT/usr/share/pixmaps/system-logo-white.png"; do
    if [[ -e "$image" ]]; then
        install -m0644 "$SOURCE_DIR/assets/onyxos-logo-transparent.png" "$image"
    fi
done
for image in \
    "$ROOT/usr/share/cockpit/branding/fedora/logo.svg" \
    "$ROOT/usr/share/cockpit/branding/fedora/favicon.svg"; do
    if [[ -e "$image" ]]; then
        install -m0644 "$SOURCE_DIR/assets/onyxos-logo.svg" "$image"
    fi
done

for index in "$ROOT/usr/share/cockpit/anaconda-webui/index.html" \
    "$ROOT/usr/share/anaconda/webui/index.html"; do
    [[ -f "$index" ]] || continue
    css="$(dirname "$index")/onyxos-overrides.css"
    cat > "$css" <<'EOF'
:root {
  --pf-v5-global--primary-color--100: #8b5cf6;
  --pf-v5-global--primary-color--200: #7c3aed;
  --pf-v6-global--primary-color--100: #8b5cf6;
  --pf-t--global--color--brand--default: #8b5cf6;
}
EOF
    python3 - "$index" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
start = "<!-- OnyxOS PatternFly stylesheet start -->"
end = "<!-- OnyxOS PatternFly stylesheet end -->"
block = (
    f"{start}\n"
    '<link id="onyxos-patternfly-overrides" rel="stylesheet" '
    'href="onyxos-overrides.css">\n'
    f"{end}"
)
html = path.read_text(encoding="utf-8")
html = re.sub(re.escape(start) + r".*?" + re.escape(end), "", html, flags=re.DOTALL)
head = re.search(r"</head\s*>", html, flags=re.IGNORECASE)
if head is None:
    raise SystemExit(f"Anaconda WebUI has no </head>: {path}")
html = html[:head.start()] + block + "\n" + html[head.start():]
path.write_text(html, encoding="utf-8", newline="\n")
PY
done

for cache_dir in "$ROOT/var/cache/dnf" "$ROOT/var/cache/libdnf5"; do
    if [[ -d "$cache_dir" ]]; then
        find "$cache_dir" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
    fi
done
for docs_dir in "$ROOT/usr/share/doc" "$ROOT/usr/share/man"; do
    if [[ -d "$docs_dir" ]]; then
        find "$docs_dir" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
    fi
done

printf 'OnyxOS refonte légère: rootfs configured.\n'
