#!/usr/bin/env bash
# ==============================================================================
# OnyxOS — build-update-rpm.sh v3.2
# Crée / incrémente le paquet onyxos-release-<VER>.rpm et régénère le dépôt
# DNF GitHub dans repo-updates/.
#
# Nouveautés v2.1 :
#   - Hook DNF5 automatique (/etc/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions)
#   - Zéro exclude bloquant (laisse passer 100% des mises à jour Fedora)
#   - Réapplication automatique de l'identité OnyxOS post-transaction
# ==============================================================================
set -euo pipefail

PURPLE='\033[38;2;139;92;246m'
GREEN='\033[38;2;16;185;129m'
RED='\033[38;2;244;63;94m'
RESET='\033[0m'
log()  { printf '%b[RPM-BUILD]%b %s\n' "$PURPLE" "$RESET" "$*"; }
ok()   { printf '%b[OK]%b %s\n'        "$GREEN"  "$RESET" "$*"; }
die()  { printf '%b[ERR]%b %s\n'       "$RED"    "$RESET" "$*" >&2; exit 1; }

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$REPO_ROOT/repo-updates"
BUILD_ROOT="/tmp/onyxos-rpm-build"

# Version : argument ou auto-incrémentation
if [[ "${1:-}" =~ ^[0-9]+\.[0-9]+$ ]]; then
    PKG_VERSION="$1"
else
    last_rpm=$(find "$REPO_DIR" -name "onyxos-release-*.noarch.rpm" 2>/dev/null | sort -V | tail -n1 || true)
    if [[ -n "$last_rpm" ]]; then
        last_ver=$(basename "$last_rpm" | sed 's/onyxos-release-//; s/-[0-9]*\.noarch\.rpm//')
        major="${last_ver%%.*}"
        minor="${last_ver##*.}"
        PKG_VERSION="${major}.$((minor + 1))"
    else
        PKG_VERSION="3.2"
    fi
fi
PKG_RELEASE="1"
PKG_NAME="onyxos-release"

log "Construction du paquet ${PKG_NAME}-${PKG_VERSION}-${PKG_RELEASE}.noarch.rpm"

command -v rpmbuild   >/dev/null 2>&1 || die "rpmbuild manquant : apt-get install rpm"
command -v createrepo_c >/dev/null 2>&1 || die "createrepo_c manquant : apt-get install createrepo-c"

rm -rf "$BUILD_ROOT"
mkdir -p "$BUILD_ROOT"/{SPECS,BUILD,RPMS,SRPMS,SOURCES}

SOURCES_DIR="$BUILD_ROOT/SOURCES"
PKG_SRCDIR="$SOURCES_DIR/${PKG_NAME}-${PKG_VERSION}"
mkdir -p "$PKG_SRCDIR/etc/yum.repos.d" \
         "$PKG_SRCDIR/etc/dnf/libdnf5-plugins/actions.d" \
         "$PKG_SRCDIR/usr/local/bin" \
         "$PKG_SRCDIR/etc/sysctl.d" \
         "$PKG_SRCDIR/etc/udev/rules.d" \
         "$PKG_SRCDIR/etc/xdg/xdg-desktop-portal" \
         "$PKG_SRCDIR/etc/systemd/system/onyxos-hw-detect.service.d" \
         "$PKG_SRCDIR/usr/share/pixmaps" \
         "$PKG_SRCDIR/usr/share/applications"

install -m0755 "$REPO_ROOT/scripts/onyxos-hw-detect" \
    "$PKG_SRCDIR/usr/local/bin/onyxos-hw-detect"
install -m0755 "$REPO_ROOT/scripts/onyxos-gpu-setup" \
    "$PKG_SRCDIR/usr/local/bin/onyxos-gpu-setup"
install -m0755 "$REPO_ROOT/scripts/onyxos-exe-launch" \
    "$PKG_SRCDIR/usr/local/bin/onyxos-exe-launch"
install -m0644 "$REPO_ROOT/scripts/onyxos-wine-exe.desktop" \
    "$PKG_SRCDIR/usr/share/applications/wine-exe.desktop"

for asset in onyxos-logo.svg onyxos-logo-transparent.png onyxos-plymouth-logo.png; do
    [[ -s "$REPO_ROOT/assets/$asset" ]] || die "Asset requis manquant : assets/$asset"
done
install -m0644 "$REPO_ROOT/assets/onyxos-logo.svg" \
    "$PKG_SRCDIR/usr/share/pixmaps/onyxos-logo.svg"
install -m0644 "$REPO_ROOT/assets/onyxos-logo-transparent.png" \
    "$PKG_SRCDIR/usr/share/pixmaps/onyxos-logo.png"
install -m0644 "$REPO_ROOT/assets/onyxos-plymouth-logo.png" \
    "$PKG_SRCDIR/usr/share/pixmaps/onyxos-plymouth-logo.png"

# 1. Dépôt GitHub OnyxOS
cat > "$PKG_SRCDIR/etc/yum.repos.d/onyxos.repo" <<'EOF'
[onyxos]
name=OnyxOS Updates (GitHub)
baseurl=https://gael66666.github.io/Onyxos/repo-updates/
enabled=1
skip_if_unavailable=True
gpgcheck=0
priority=90
EOF

# 2. Hook DNF5 automatique (libdnf5-plugin-actions)
cat > "$PKG_SRCDIR/etc/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions" <<'EOF'
# Réapplique l'identité OnyxOS après toute mise à jour sans rien bloquer
post_transaction::::/usr/local/bin/onyxos-rebrand-hook
EOF

# 3. Script de réapplication d'identité
cat > "$PKG_SRCDIR/usr/local/bin/onyxos-rebrand-hook" <<'EOF'
#!/bin/sh
# Réapplique l'identité OnyxOS après une transaction DNF
OS_RELEASE=/etc/os-release
[ -L "$OS_RELEASE" ] && OS_RELEASE="$(readlink -f "$OS_RELEASE")"
if [ -f "$OS_RELEASE" ]; then
sed -i \
    -e 's/^NAME=.*/NAME="OnyxOS"/' \
    -e 's/^PRETTY_NAME=.*/PRETTY_NAME="OnyxOS @VERSION@"/' \
    -e 's/^ID=.*/ID=onyxos/' \
    -e 's/^VERSION=.*/VERSION="@VERSION@ (Onyx)"/' \
    -e 's/^VERSION_ID=.*/VERSION_ID=45/' \
    -e 's/^PLATFORM_ID=.*/PLATFORM_ID="platform:f45"/' \
    -e 's|^CPE_NAME=.*|CPE_NAME="cpe:/o:onyxos:onyxos:45"|' \
    "$OS_RELEASE"
grep -q '^PLATFORM_ID=' "$OS_RELEASE" || printf 'PLATFORM_ID="platform:f45"\n' >> "$OS_RELEASE"
fi
[ -L /etc/os-release ] || ln -sf ../usr/lib/os-release /etc/os-release
printf 'OnyxOS release @VERSION@ (Onyx)\n' > /etc/onyxos-release
[ -f /etc/hostname ] || printf 'onyxos\n' > /etc/hostname

if [ -f /usr/share/pixmaps/onyxos-logo.png ]; then
    cp -f /usr/share/pixmaps/onyxos-logo.png /usr/share/pixmaps/system-logo-white.png
    cp -f /usr/share/pixmaps/onyxos-logo.png /usr/share/pixmaps/fedora-logo.png
    cp -f /usr/share/pixmaps/onyxos-logo.png /usr/share/pixmaps/fedora-logo-small.png
fi
if [ -f /usr/share/pixmaps/onyxos-plymouth-logo.png ]; then
    for pdir in /usr/share/plymouth/themes/onyxos /usr/share/plymouth/themes/spinner /usr/share/plymouth/themes/bgrt; do
        [ -d "$pdir" ] && cp -f /usr/share/pixmaps/onyxos-plymouth-logo.png "$pdir/watermark.png"
    done
fi
if [ -f /usr/share/pixmaps/onyxos-logo.svg ]; then
    [ -d /usr/share/cockpit/branding/fedora ] && \
        cp -f /usr/share/pixmaps/onyxos-logo.svg /usr/share/cockpit/branding/fedora/logo.svg
    for fdir in /usr/share/cockpit/anaconda-webui /usr/share/anaconda/webui /usr/share/anaconda/pixmaps; do
        [ -d "$fdir" ] && find "$fdir" -type f \( -iname '*fedora*' -o -iname '*logo*' \) -name '*.svg' \
            -exec cp -f /usr/share/pixmaps/onyxos-logo.svg {} \;
    done
fi
sysctl -p /etc/sysctl.d/99-onyxos-gaming.conf >/dev/null
command -v udevadm >/dev/null 2>&1 && udevadm control --reload
command -v systemctl >/dev/null 2>&1 && systemctl daemon-reload
EOF
sed -i "s/@VERSION@/${PKG_VERSION}/g" "$PKG_SRCDIR/usr/local/bin/onyxos-rebrand-hook"
chmod 0755 "$PKG_SRCDIR/usr/local/bin/onyxos-rebrand-hook"

cat > "$PKG_SRCDIR/etc/sysctl.d/99-onyxos-gaming.conf" <<'EOF'
vm.max_map_count = 2147483642
vm.vfs_cache_pressure = 50
vm.swappiness = 100
vm.page-cluster = 0
EOF

cat > "$PKG_SRCDIR/etc/udev/rules.d/60-onyxos-ioschedulers.rules" <<'EOF'
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}=="*none*", ATTR{queue/scheduler}="none"
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}=="*mq-deadline*", ATTR{queue/scheduler}="mq-deadline"
ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd[a-z]*", ATTR{queue/rotational}=="1", ATTR{queue/scheduler}=="*bfq*", ATTR{queue/scheduler}="bfq"
EOF

cat > "$PKG_SRCDIR/etc/xdg/xdg-desktop-portal/kde-portals.conf" <<'EOF'
[preferred]
default=kde
EOF

cat > "$PKG_SRCDIR/etc/systemd/system/onyxos-hw-detect.service.d/override.conf" <<'EOF'
[Service]
ExecStartPre=
ExecStartPre=/bin/sleep 45
Nice=19
IOSchedulingClass=idle
EOF

(cd "$SOURCES_DIR" && tar czf "${PKG_NAME}-${PKG_VERSION}.tar.gz" "${PKG_NAME}-${PKG_VERSION}")

cat > "$BUILD_ROOT/SPECS/${PKG_NAME}.spec" <<SPEC
Name:       ${PKG_NAME}
Version:    ${PKG_VERSION}
Release:    ${PKG_RELEASE}%{?dist}
Summary:    OnyxOS release files, update repository and DNF5 hook
License:    GPL-3.0-only
URL:        https://github.com/Gael66666/Onyxos
Source0:    %{name}-%{version}.tar.gz
BuildArch:  noarch

%description
Fournit la configuration officielle d'OnyxOS ${PKG_VERSION} :
- Configuration du dépôt DNF GitHub (gael66666.github.io/Onyxos/repo-updates)
- Hook DNF5 transparent qui laisse passer 100%% des mises à jour Fedora
  et maintient l'identité OnyxOS intacte sans aucun blocage.
- Détection matérielle et préparation prudente des pilotes graphiques.
- Conseil de recherche d'une application Linux native avant l'exécution Wine.

%prep
%setup -q

%install
install -Dm644 etc/yum.repos.d/onyxos.repo \
    %{buildroot}/%{_sysconfdir}/yum.repos.d/onyxos.repo
install -Dm644 etc/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions \
    %{buildroot}/%{_sysconfdir}/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions
install -Dm755 usr/local/bin/onyxos-rebrand-hook \
    %{buildroot}/%{_prefix}/local/bin/onyxos-rebrand-hook
install -Dm755 usr/local/bin/onyxos-hw-detect \
    %{buildroot}/%{_prefix}/local/bin/onyxos-hw-detect
install -Dm755 usr/local/bin/onyxos-gpu-setup \
    %{buildroot}/%{_prefix}/local/bin/onyxos-gpu-setup
install -Dm755 usr/local/bin/onyxos-exe-launch \
    %{buildroot}/%{_prefix}/local/bin/onyxos-exe-launch
install -Dm644 usr/share/applications/wine-exe.desktop \
    %{buildroot}/%{_datadir}/applications/wine-exe.desktop
install -Dm644 etc/sysctl.d/99-onyxos-gaming.conf \
    %{buildroot}/%{_sysconfdir}/sysctl.d/99-onyxos-gaming.conf
install -Dm644 etc/udev/rules.d/60-onyxos-ioschedulers.rules \
    %{buildroot}/%{_sysconfdir}/udev/rules.d/60-onyxos-ioschedulers.rules
install -Dm644 etc/xdg/xdg-desktop-portal/kde-portals.conf \
    %{buildroot}/%{_sysconfdir}/xdg/xdg-desktop-portal/kde-portals.conf
install -Dm644 etc/systemd/system/onyxos-hw-detect.service.d/override.conf \
    %{buildroot}/%{_sysconfdir}/systemd/system/onyxos-hw-detect.service.d/override.conf
install -Dm644 usr/share/pixmaps/onyxos-logo.svg \
    %{buildroot}/%{_datadir}/pixmaps/onyxos-logo.svg
install -Dm644 usr/share/pixmaps/onyxos-logo.png \
    %{buildroot}/%{_datadir}/pixmaps/onyxos-logo.png
install -Dm644 usr/share/pixmaps/onyxos-plymouth-logo.png \
    %{buildroot}/%{_datadir}/pixmaps/onyxos-plymouth-logo.png

%files
%{_sysconfdir}/yum.repos.d/onyxos.repo
%{_sysconfdir}/dnf/libdnf5-plugins/actions.d/onyxos-rebrand.actions
%{_prefix}/local/bin/onyxos-rebrand-hook
%{_prefix}/local/bin/onyxos-hw-detect
%{_prefix}/local/bin/onyxos-gpu-setup
%{_prefix}/local/bin/onyxos-exe-launch
%{_datadir}/applications/wine-exe.desktop
%{_sysconfdir}/sysctl.d/99-onyxos-gaming.conf
%{_sysconfdir}/udev/rules.d/60-onyxos-ioschedulers.rules
%{_sysconfdir}/xdg/xdg-desktop-portal/kde-portals.conf
%{_sysconfdir}/systemd/system/onyxos-hw-detect.service.d/override.conf
%{_datadir}/pixmaps/onyxos-logo.svg
%{_datadir}/pixmaps/onyxos-logo.png
%{_datadir}/pixmaps/onyxos-plymouth-logo.png

%post
OS_RELEASE=/etc/os-release
if [ -L "\$OS_RELEASE" ]; then OS_RELEASE=/usr/lib/os-release; fi
if [ -f "\$OS_RELEASE" ]; then
    sed -i 's/^VERSION_ID=.*/VERSION_ID=45/' "\$OS_RELEASE"
    sed -i 's/^PLATFORM_ID=.*/PLATFORM_ID="platform:f45"/' "\$OS_RELEASE"
    grep -q '^PLATFORM_ID=' "\$OS_RELEASE" || printf 'PLATFORM_ID="platform:f45"\n' >> "\$OS_RELEASE"
fi
for appletsrc in /home/*/.config/plasma-org.kde.plasma.desktop-appletsrc; do
    [ -f "\$appletsrc" ] || continue
    sed -i 's/org\.kde\.plasma\.spacer/org.kde.plasma.panelspacer/g' "\$appletsrc"
done
/usr/local/bin/onyxos-rebrand-hook
exit 0

%changelog
* $(LC_ALL=C date '+%a %b %d %Y') OnyxOS Team <noreply@onyxos> - ${PKG_VERSION}-${PKG_RELEASE}
- OnyxOS release ${PKG_VERSION} — Hook DNF5 transparent et dépôt GitHub
SPEC

rpmbuild -bb \
    --define "_topdir $BUILD_ROOT" \
    --define "_rpmdir $BUILD_ROOT/RPMS" \
    "$BUILD_ROOT/SPECS/${PKG_NAME}.spec"

mkdir -p "$REPO_DIR"
find "$BUILD_ROOT/RPMS" -name "*.rpm" -exec cp -f {} "$REPO_DIR/" \;
ok "RPM copié dans $REPO_DIR"

createrepo_c --update "$REPO_DIR"
ok "Index repodata régénéré dans $REPO_DIR"

echo ""
log "Contenu de repo-updates/ :"
ls -lh "$REPO_DIR"/*.rpm 2>/dev/null || true
echo ""
ok "Dépôt OnyxOS prêt."
