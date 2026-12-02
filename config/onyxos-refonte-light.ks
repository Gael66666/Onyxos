#version=F45
# Candidate « Refonte légère » OnyxOS, sans numéro de version attribué.
# Fedora release packages remain installed so DNF keeps releasever=45.
lang fr_FR.UTF-8
keyboard fr
timezone Europe/Paris --utc
authselect select minimal
selinux --enforcing
firewall --enabled --service=mdns
network --bootproto=dhcp --device=link --activate --onboot=on
services --enabled=NetworkManager,sddm --disabled=sshd

url --url=https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/
repo --name=fedora --baseurl=https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/ --install
repo --name=updates --mirrorlist=https://mirrors.fedoraproject.org/mirrorlist?repo=updates-released-f45&arch=x86_64 --install

shutdown
bootloader --location=none
zerombr
clearpart --all --initlabel
reqpart
part / --size=16384 --fstype=ext4
rootpw --lock

%packages --excludedocs
@^kde-desktop-environment
@firefox
@libreoffice
@anaconda-tools
@hardware-support

anaconda
anaconda-install-env-deps
anaconda-live
aajohan-comfortaa-fonts
bluedevil
dolphin
konsole
plasma-discover
plasma-systemsettings
cups
cups-client
cups-filters
cups-pk-helper
curl
dracut-config-generic
dracut-live
efibootmgr
grub2-efi-x64
grub2-pc
glibc-all-langpacks
hplip
kernel
kernel-modules
kernel-modules-extra
livesys-scripts
system-config-printer
python3
plymouth
plymouth-plugin-script
plymouth-system-theme
sddm
sddm-kcm
sddm-wayland-plasma
shim-x64

# Preserve everyday KDE features while excluding redundant optional applications.
-digikam
-k3b
-kipi-plugins
-krusader
-ktorrent
-mediawriter
%end

%post --erroronfail
#!/bin/bash
set -euo pipefail

dnf -y --nogpgcheck --setopt=max_parallel_downloads=20 \
    install \
    https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-45.noarch.rpm \
    https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-45.noarch.rpm

dnf -y --nogpgcheck --setopt=max_parallel_downloads=20 \
    swap --allowerasing ffmpeg-free ffmpeg

dnf -y --setopt=max_parallel_downloads=20 \
    --setopt=install_weak_deps=False \
    --setopt=fedora.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    --setopt=updates.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    install \
    gstreamer1-plugins-good gstreamer1-plugins-bad-free gstreamer1-plugins-ugly \
    mesa-va-drivers usbutils pciutils mokutil gamemode \
    papirus-icon-theme timeshift rsms-inter-fonts google-noto-sans-fonts \
    jetbrains-mono-fonts-all ffmpegthumbs kdegraphics-thumbnailers \
    kde-connect spectacle ark p7zip p7zip-plugins unrar libdnf5-plugin-actions \
    wine wine-core wine-common wine-desktop wine-mono \
    mingw32-wine-gecko mingw64-wine-gecko winetricks \
    mesa-vulkan-drivers

dnf -y --setopt=max_parallel_downloads=20 \
    --setopt=fedora.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    --setopt=updates.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    upgrade \
    glibc libgcc libstdc++ freetype gnutls mesa-dri-drivers mesa-vulkan-drivers pipewire-alsa zstd

dnf -y --setopt=max_parallel_downloads=20 \
    --setopt=install_weak_deps=False \
    --setopt=fedora.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    --setopt=updates.gpgkey=file:///usr/share/pki/rpm-gpg/RPM-GPG-KEY-fedora-45-x86_64 \
    install \
    wine-core.i686 glibc.i686 libgcc.i686 libstdc++.i686 \
    freetype.i686 gnutls.i686 mesa-dri-drivers.i686 \
    mesa-vulkan-drivers.i686 pipewire-alsa.i686

source_commit="@ONYXOS_SOURCE_COMMIT@"
archive="/tmp/onyxos-source-${source_commit}.tar.gz"
source_dir="/tmp/onyxos-source"
curl --fail --location --retry 5 --retry-delay 3 \
    "https://codeload.github.com/Gael66666/Onyxos/tar.gz/${source_commit}" \
    --output "$archive"
mkdir -p "$source_dir"
tar -xzf "$archive" --strip-components=1 -C "$source_dir"
bash "$source_dir/scripts/configure-onyxos-refonte-root.sh" / "$source_dir"
rm -rf "$source_dir" "$archive"

%end
