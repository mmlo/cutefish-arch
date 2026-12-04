#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# build-iso-in-vm.sh — Build Cutefish OS (Arch Linux) ISO from INSIDE the VM
# ══════════════════════════════════════════════════════════════════════════════
# Segue fielmente os padrões da ISO oficial do Cutefish (cutefish-dm, Plymouth
# cutefish-logo, GRUB tema oficial 800x600 hidden 1s, cutefish-installer
# adaptado para Arch, fontes oficiais Inter/Noto Mono) + customizações do
# projeto (base Arch Linux, App Center EN/PT-BR, yay, atalhos do compositor).
# ══════════════════════════════════════════════════════════════════════════════

set -euo pipefail
PW=archuser
echo "$PW" | sudo -S -v

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║       Cutefish OS (Arch Linux) — ISO Build (inside VM)      ║"
echo "╚══════════════════════════════════════════════════════════════╝"

# ─── Step 1: Install archiso & check disk space ───
echo ""
echo "▶ [1/9] Installing archiso..."
sudo pacman -S --needed --noconfirm archiso squashfs-tools

AVAIL_GB=$(df -BG --output=avail / | tail -1 | tr -dc '0-9')
echo "  Espaço livre em /: ${AVAIL_GB} GB"
if [ "$AVAIL_GB" -lt 10 ]; then
    echo "  ⚠ Pouco espaço (<10 GB). Limpando cache antigo em ~/aur e /var/cache/pacman/pkg..."
    sudo pacman -Sc --noconfirm || true
fi

# ─── Step 2: Create profile from releng base ───
echo ""
echo "▶ [2/9] Creating Cutefish archiso profile..."
PROFILE="$HOME/cutefish-iso/profile"
WORK="$HOME/cutefish-iso/work"
OUT="$HOME/cutefish-iso/out"

sudo rm -rf "$PROFILE" "$WORK"
mkdir -p "$PROFILE" "$WORK" "$OUT"
cp -a /usr/share/archiso/configs/releng/* "$PROFILE/"

# Enable [multilib] repository so Steam & 32-bit Vulkan/Wine libs work out of the box
enable_multilib() {
    local conf="$1"
    [ -f "$conf" ] || return 0
    sudo python3 - "$conf" <<'PY'
import re, sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text()
s = re.sub(r'^#\[multilib\]\n#Include = /etc/pacman\.d/mirrorlist',
           '[multilib]\nInclude = /etc/pacman.d/mirrorlist', s, flags=re.M)
p.write_text(s)
PY
}
enable_multilib "$PROFILE/pacman.conf"
sudo install -d "$PROFILE/airootfs/etc"
[ -f "$PROFILE/airootfs/etc/pacman.conf" ] || sudo cp -a /etc/pacman.conf "$PROFILE/airootfs/etc/pacman.conf"
enable_multilib "$PROFILE/airootfs/etc/pacman.conf"

# ─── Step 3: Customize packages ───
echo ""
echo "▶ [3/9] Customizing package list..."
cat >> "$PROFILE/packages.x86_64" <<'PACKAGES'

# ═══ Cutefish OS (Arch Linux) additions ═══
# Wayland, GPU & Hardware real
wayland
wayland-protocols
mesa
libdrm
libglvnd
libxkbcommon
libinput
libxcursor
seatd
xorg-xwayland
vulkan-intel
vulkan-radeon
intel-media-driver
libva-mesa-driver
intel-ucode
amd-ucode

# Qt6 & Runtime deps for Cutefish apps
qt6-base
qt6-declarative
qt6-wayland
qt6-translations
icu
fontconfig
expat
curl
libzip
poppler
qrencode
mpv
ffmpeg
libva
librsvg
adwaita-icon-theme
sound-theme-freedesktop

# Audio (PipeWire + Intel SOF UCM)
pipewire
pipewire-pulse
pipewire-alsa
wireplumber
alsa-ucm-conf
rtkit

# 2-in-1 / Tablet & Performance stack (One-Netbook T1 & convertibles)
iio-sensor-proxy
thermald
fprintd
python-evdev
python-gobject
i2c-tools
zram-generator

# System services & desktop integration
accountsservice
polkit
gsettings-desktop-schemas
xdg-user-dirs
xdg-utils
xdg-desktop-portal
upower
power-profiles-daemon
udisks2
fuse3
gnome-keyring
bluez
bluez-utils
networkmanager
openssh
sudo

# Fonts
gnu-free-fonts
noto-fonts
noto-fonts-cjk
noto-fonts-emoji
ttf-liberation

# Filesystem & installer tools
e2fsprogs
exfatprogs
dosfstools
ntfs-3g
btrfs-progs
xfsprogs
parted
gptfdisk
squashfs-tools
util-linux

# Boot (official Cutefish stack: GRUB + Plymouth)
grub
efibootmgr
os-prober
plymouth

# Shell, Browser & App Center / AUR runtime
archlinux-appstream-data
zsh
zsh-syntax-highlighting
zsh-autosuggestions
bash-completion
firefox
pacman-contrib
nodejs
npm
git
base-devel
gtk3
libarchive
libmtp
smbclient
libssh
libheif
libjxl
openjpeg2
highway
abseil-cpp
libwebp
libtiff
lcms2

# Reef (macOS .app/.dmg/.pkg compatibility layer) & Cutefish WebKit runtime
libxml2-legacy
hyphen
hyphen-en
libexttextcat
libsndfile
libcups
enchant
libxslt
libbsd
bubblewrap
xdg-dbus-proxy
gst-plugins-base
gst-plugins-good
libpsl
libseccomp
harfbuzz-icu
libavif
PACKAGES

# Auto-detect ALL official repo packages owning shared libraries linked by any Cutefish binary/plugin
# (intersected with pacman -Ssq so AUR/local libs like lzfse/libical3 stay in the binary overlay)
echo "  Auto-detecting runtime shared library dependencies via ldd..."
comm -12 \
    <(ldd /usr/bin/cutefish-* /usr/libexec/cutefish-* /usr/lib/libcutefish*.so* \
          /usr/lib/qt6/plugins/*/libcutefish* 2>/dev/null \
          | awk '/=> \//{print $3}' | sort -u \
          | xargs -r pacman -Qoq 2>/dev/null | sort -u) \
    <(pacman -Ssq | sort -u) \
    >> "$PROFILE/packages.x86_64" || true

# Remove unnecessary server/rescue tools inherited from archiso releng (~300-400 MB smaller ISO)
grep -vxE 'clonezilla|cloud-init|brltty|espeakup|irssi|lynx|lftp|darkhttpd|fsarchiver|ddrescue|gpart|partclone|testdisk|ndisc6|openconnect|vpnc|rxvt-unicode-terminfo|foot-terminfo' \
    "$PROFILE/packages.x86_64" > "$PROFILE/packages.x86_64.slim"
mv "$PROFILE/packages.x86_64.slim" "$PROFILE/packages.x86_64"

# Deduplicate packages.x86_64 while preserving comments/order
awk '/^[[:space:]]*(#|$)/ { print; next } !seen[$0]++ { print }' \
    "$PROFILE/packages.x86_64" > "$PROFILE/packages.x86_64.tmp"
mv "$PROFILE/packages.x86_64.tmp" "$PROFILE/packages.x86_64"

# ─── Step 4: Create the Cutefish binary & asset overlay ───
echo ""
echo "▶ [4/9] Collecting Cutefish binaries, libraries, themes & translations..."
AIROOTFS="$PROFILE/airootfs"

# Binaries (Cutefish + Reef + yay)
sudo install -d "$AIROOTFS/usr/bin"
for bin in /usr/bin/cutefish-* /usr/bin/reef /usr/bin/reef-authhelper /usr/bin/reef-diagnose; do
    [ -e "$bin" ] || continue
    sudo cp -a "$bin" "$AIROOTFS/usr/bin/"
done
[ -x /usr/bin/yay ] && sudo install -Dm755 /usr/bin/yay "$AIROOTFS/usr/bin/yay"

# Libexec (Cutefish + Reef + WebKit)
sudo install -d "$AIROOTFS/usr/libexec"
for f in /usr/libexec/cutefish-*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/libexec/"
done

# Libraries (libcutefish*, liblzfse*, libical*.so.3*, cutefish-reef + isolated compat libs)
sudo install -d "$AIROOTFS/usr/lib"
for lib in /usr/lib/libcutefish*.so* /usr/lib/liblzfse.so* /usr/lib/libical*.so.3*; do
    [ -e "$lib" ] || continue
    sudo cp -a "$lib" "$AIROOTFS/usr/lib/"
done
[ -d /usr/lib/cutefish ] && sudo cp -a /usr/lib/cutefish "$AIROOTFS/usr/lib/"
[ -d /usr/lib/cutefish-reef ] && sudo cp -a /usr/lib/cutefish-reef "$AIROOTFS/usr/lib/"

# Reef thumbnailer & full license/attribution docs (BSD-3-Clause, APSL-2.0 source, LGPL, Apache-2.0)
if [ -f /usr/share/thumbnailers/cutefish-reef.thumbnailer ]; then
    sudo install -d "$AIROOTFS/usr/share/thumbnailers"
    sudo cp -a /usr/share/thumbnailers/cutefish-reef.thumbnailer "$AIROOTFS/usr/share/thumbnailers/"
fi
for docdir in /usr/share/doc/cutefish-reef /usr/share/doc/cutefish-webkit; do
    if [ -d "$docdir" ]; then
        sudo install -d "$AIROOTFS/usr/share/doc"
        sudo cp -a "$docdir" "$AIROOTFS/usr/share/doc/"
    fi
done

# Qt6 plugins
for d in /usr/lib/qt6/plugins/*/; do
    [ -d "$d" ] || continue
    for f in "$d"libcutefish*; do
        [ -e "$f" ] || continue
        tgt="$AIROOTFS$(dirname "$f")"
        sudo install -d "$tgt"
        sudo cp -a "$f" "$tgt/"
    done
done

# Strip unneeded debug symbols from Arch-compiled Cutefish binaries & libraries for faster cold-start and smaller ISO
# (Explicitly keep Reef & cutefish-webkit untouched to preserve patched RUNPATH and Mach-O frameworks)
echo "  Stripping unneeded symbols from Cutefish binaries and libraries..."
sudo find "$AIROOTFS/usr/bin" "$AIROOTFS/usr/libexec" "$AIROOTFS/usr/lib" -maxdepth 2 \
    -type f \( -name 'cutefish-*' -o -name 'libcutefish*.so*' -o -name 'liblzfse.so*' -o -name 'libical*.so.3*' \) \
    ! -name 'libcutefish-webkit*' \
    -exec strip --strip-unneeded {} + 2>/dev/null || true

# Share directories (cutefish, cutefish-*, wallpapers/backgrounds, icons)
sudo install -d "$AIROOTFS/usr/share"
[ -d /usr/share/cutefish ] && sudo cp -a /usr/share/cutefish "$AIROOTFS/usr/share/"
for d in /usr/share/cutefish-*/; do
    [ -d "$d" ] && sudo cp -a "$d" "$AIROOTFS/usr/share/"
done
sudo install -d "$AIROOTFS/usr/share/icons"
for idir in /usr/share/icons/Cutefish* /usr/share/icons/cutefish* /usr/share/icons/Crule* /usr/share/icons/crule*; do
    [ -d "$idir" ] && sudo cp -a "$idir" "$AIROOTFS/usr/share/icons/"
done
if [ -d /usr/share/icons/hicolor ]; then
    while IFS= read -r -d '' hicon; do
        tgt="$AIROOTFS$(dirname "$hicon")"
        sudo install -d "$tgt"
        sudo cp -a "$hicon" "$tgt/"
    done < <(find /usr/share/icons/hicolor -iname '*cutefish*' -print0 2>/dev/null)
fi
if [ -d /usr/share/backgrounds/cutefishos ]; then
    sudo install -d "$AIROOTFS/usr/share/backgrounds"
    sudo cp -a /usr/share/backgrounds/cutefishos "$AIROOTFS/usr/share/backgrounds/"
fi

# Translations (all 19 locales including pt_BR for settings/App Center/installer/dm/etc.)
for mo in /usr/share/locale/*/LC_MESSAGES/cutefish-*.mo; do
    [ -e "$mo" ] || continue
    tgt="$AIROOTFS$(dirname "$mo")"
    sudo install -d "$tgt"
    sudo cp -a "$mo" "$tgt/"
done

# Sessions, applications & XDG autostart (incl. cutefish-installer --autostart)
sudo install -d "$AIROOTFS/usr/share/wayland-sessions" "$AIROOTFS/usr/share/applications" "$AIROOTFS/etc/xdg/autostart"
for f in /usr/share/wayland-sessions/cutefish*.desktop; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/wayland-sessions/"
done
for f in /usr/share/applications/cutefish*.desktop; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/applications/"
done
for f in /etc/xdg/autostart/cutefish*.desktop; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/etc/xdg/autostart/"
done

# D-Bus (system + session) & xdg-desktop-portal
sudo install -d \
    "$AIROOTFS/usr/share/dbus-1/system.d" \
    "$AIROOTFS/usr/share/dbus-1/system-services" \
    "$AIROOTFS/usr/share/dbus-1/services" \
    "$AIROOTFS/usr/share/xdg-desktop-portal/portals"
for f in /usr/share/dbus-1/system.d/org.cutefish.*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/dbus-1/system.d/"
done
for f in /usr/share/dbus-1/system-services/org.cutefish.*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/dbus-1/system-services/"
done
for f in /usr/share/dbus-1/services/org.cutefish.* /usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.cutefish.service; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/dbus-1/services/"
done
[ -f /usr/share/xdg-desktop-portal/cutefish-portals.conf ] && \
    sudo cp -a /usr/share/xdg-desktop-portal/cutefish-portals.conf "$AIROOTFS/usr/share/xdg-desktop-portal/"
[ -f /usr/share/xdg-desktop-portal/portals/cutefish.portal ] && \
    sudo cp -a /usr/share/xdg-desktop-portal/portals/cutefish.portal "$AIROOTFS/usr/share/xdg-desktop-portal/portals/"

# Polkit actions & rules
sudo install -d "$AIROOTFS/usr/share/polkit-1/actions" "$AIROOTFS/usr/share/polkit-1/rules.d"
for f in /usr/share/polkit-1/actions/org.cutefish.*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/polkit-1/actions/"
done
for f in /usr/share/polkit-1/rules.d/60-cutefish-*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/share/polkit-1/rules.d/"
done

# Systemd units, sysusers.d, tmpfiles.d & PAM (already Arch-adapted by 29-official-boot-and-dm.sh)
sudo install -d "$AIROOTFS/usr/lib/systemd/system" "$AIROOTFS/usr/lib/sysusers.d" "$AIROOTFS/usr/lib/tmpfiles.d" "$AIROOTFS/etc/pam.d"
for f in /usr/lib/systemd/system/cutefish*.service; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/usr/lib/systemd/system/"
done
[ -f /usr/lib/sysusers.d/cutefish-dm.conf ] && sudo cp -a /usr/lib/sysusers.d/cutefish-dm.conf "$AIROOTFS/usr/lib/sysusers.d/"
sudo tee "$AIROOTFS/usr/lib/tmpfiles.d/cutefish-dm.conf" >/dev/null <<'TMPF'
d /var/lib/cutefish-dm 0755 root root -
d /var/lib/cutefish-greeter 0750 cutefish-greeter cutefish-greeter -
TMPF
sudo tee "$AIROOTFS/usr/lib/tmpfiles.d/cutefish-reef.conf" >/dev/null <<'REEFTMP'
d /Applications 2775 root wheel -
a+ /Applications - - - - g:wheel:rwx,d:g:wheel:rwx
d /Volumes 1777 root root -
REEFTMP
for f in /etc/pam.d/cutefish*; do
    [ -e "$f" ] && sudo cp -a "$f" "$AIROOTFS/etc/pam.d/"
done

# Plymouth & GRUB official themes
sudo install -d "$AIROOTFS/usr/share/plymouth/themes" "$AIROOTFS/etc/plymouth" "$AIROOTFS/usr/share/grub/themes/cutefish"
for d in /usr/share/plymouth/themes/cutefish*; do
    [ -d "$d" ] && sudo cp -a "$d" "$AIROOTFS/usr/share/plymouth/themes/"
done
sudo tee "$AIROOTFS/etc/plymouth/plymouthd.conf" >/dev/null <<'EOF'
[Daemon]
Theme=cutefish-logo
ShowDelay=0
EOF
[ -d /usr/share/grub/themes/cutefish ] && \
    sudo cp -a /usr/share/grub/themes/cutefish/* "$AIROOTFS/usr/share/grub/themes/cutefish/"

# Official fonts (Inter OTF + Noto Mono)
if [ -d /usr/local/share/fonts/cutefish-official ]; then
    sudo install -d "$AIROOTFS/usr/local/share/fonts"
    sudo cp -a /usr/local/share/fonts/cutefish-official "$AIROOTFS/usr/local/share/fonts/"
fi

# Firefox global menu policy (official cutefish-desktop)
if [ -f /etc/firefox/policies/policies.json ]; then
    sudo install -d "$AIROOTFS/etc/firefox/policies"
    sudo cp -a /etc/firefox/policies/policies.json "$AIROOTFS/etc/firefox/policies/"
fi

# App Center helpers & sudoers (%wheel, TTY-less — written directly since /etc/sudoers.d is 0750 root:root)
sudo install -d "$AIROOTFS/usr/local/lib/cutefish-extras"
sudo install -d -m 750 "$AIROOTFS/etc/sudoers.d"
for helper in run-install.sh pacman-wrapper.sh waydroid-helper.sh wine-helper.sh reef-helper.sh appmeta-helper.py apk-open.sh exe-open.sh; do
    if [ -f "/usr/local/lib/cutefish-extras/$helper" ]; then
        sudo install -m 755 "/usr/local/lib/cutefish-extras/$helper" "$AIROOTFS/usr/local/lib/cutefish-extras/"
    fi
done
if sudo test -f /etc/sudoers.d/cutefish-appcenter; then
    sudo install -m 440 /etc/sudoers.d/cutefish-appcenter "$AIROOTFS/etc/sudoers.d/cutefish-appcenter"
else
    sudo tee "$AIROOTFS/etc/sudoers.d/cutefish-appcenter" >/dev/null <<'SUDOERS'
# Cutefish App Center — hardened privilege boundary for %wheel
%wheel ALL=(root) NOPASSWD: /usr/local/lib/cutefish-extras/pacman-wrapper.sh
%wheel ALL=(root) NOPASSWD: /usr/bin/pacman
SUDOERS
    sudo chmod 0440 "$AIROOTFS/etc/sudoers.d/cutefish-appcenter"
fi
sudo visudo -c -f "$AIROOTFS/etc/sudoers.d/cutefish-appcenter"

# 2-in-1 / Tablet utilities (auto-rotation, on-screen keyboard, uinput & diagnostics)
sudo install -d "$AIROOTFS/usr/local/bin" "$AIROOTFS/etc/systemd/user/default.target.wants" \
    "$AIROOTFS/etc/udev/rules.d" "$AIROOTFS/etc/modules-load.d"
for tool in cutefish-autorotate cutefish-rotate-lock cutefish-osk cutefish-tablet-check; do
    if [ -f "/usr/local/bin/$tool" ]; then
        sudo install -m 755 "/usr/local/bin/$tool" "$AIROOTFS/usr/local/bin/$tool"
    fi
done
if [ -f /etc/systemd/user/cutefish-autorotate.service ]; then
    sudo install -m 644 /etc/systemd/user/cutefish-autorotate.service "$AIROOTFS/etc/systemd/user/cutefish-autorotate.service"
    sudo ln -sf /etc/systemd/user/cutefish-autorotate.service "$AIROOTFS/etc/systemd/user/default.target.wants/cutefish-autorotate.service"
fi
sudo tee "$AIROOTFS/etc/udev/rules.d/60-cutefish-uinput.rules" >/dev/null <<'UINPUT_RULE'
KERNEL=="uinput", SUBSYSTEM=="misc", MODE="0660", GROUP="input", TAG+="uaccess"
UINPUT_RULE
echo "uinput" | sudo tee "$AIROOTFS/etc/modules-load.d/cutefish-uinput.conf" >/dev/null
sudo tee "$AIROOTFS/etc/environment" >/dev/null <<'ENVEOF'
MOZ_ENABLE_WAYLAND=1
MOZ_USE_XINPUT2=1
ENVEOF

# zram compressed swap (zstd) + desktop/tablet memory tuning
sudo install -d "$AIROOTFS/etc/systemd" "$AIROOTFS/etc/sysctl.d"
sudo tee "$AIROOTFS/etc/systemd/zram-generator.conf" >/dev/null <<'ZRAM'
[zram0]
zram-size = min(ram / 2, 8192)
compression-algorithm = zstd
swap-priority = 100
ZRAM
sudo tee "$AIROOTFS/etc/sysctl.d/99-cutefish-zram.conf" >/dev/null <<'SYSCTL'
vm.swappiness = 180
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
vm.page-cluster = 0
SYSCTL

# Default Dock pins for new users & live session (cutefishConfig("shell") -> ~/.config/cutefish/shell.conf)
sudo install -d "$AIROOTFS/etc/skel/.config/cutefish"
sudo tee "$AIROOTFS/etc/skel/.config/cutefish/shell.conf" >/dev/null <<'SHELLCONF'
[Dock]
Pinned=cutefish-filemanager, cutefish-terminal, firefox, cutefish-appcenter, cutefish-settings, cutefish-calculator, cutefish-screenshot, cutefish-videoplayer
SHELLCONF

# Healthy global default Arch mirrorlist for installed systems
sudo install -d "$AIROOTFS/etc/pacman.d"
sudo tee "$AIROOTFS/etc/pacman.d/mirrorlist" >/dev/null <<'MIRRORLIST'
# Cutefish OS (Arch Linux) — default global mirrors
Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch
Server = https://mirror.rackspace.com/archlinux/$repo/os/$arch
Server = https://mirror.osbeck.com/archlinux/$repo/os/$arch
Server = https://archlinux.c3sl.ufpr.br/$repo/os/$arch
Server = https://fastly.mirror.pkgbuild.com/$repo/os/$arch
MIRRORLIST

# Oculta utilitários técnicos do Arch/releng e dependências (mpv, stoken, v4l-utils, CLI)
# que não devem poluir o menu de aplicativos do Cutefish
sudo install -d "$AIROOTFS/usr/local/share/applications"
for hidden in qv4l2.desktop qvidcap.desktop mpv.desktop stoken-gui.desktop stoken-gui-small.desktop lftp.desktop vim.desktop cutefish-debinstaller.desktop; do
    sudo tee "$AIROOTFS/usr/local/share/applications/$hidden" >/dev/null <<'HIDE'
[Desktop Entry]
Type=Application
Name=Hidden Utility
NoDisplay=true
HIDE
done

echo "  ✅ Binary & asset overlay created"

# ─── Step 5: Configure live session (preserving releng system users!) ───
echo ""
echo "▶ [5/9] Configuring live session with cutefish-dm..."

# os-release (read by Settings -> About, hostnamectl & system tools)
sudo tee "$AIROOTFS/etc/os-release" >/dev/null <<'EOF'
NAME="Cutefish OS"
PRETTY_NAME="Cutefish OS (Arch Linux — Beta 1)"
ID=cutefish
ID_LIKE=arch
VERSION="Beta 1"
VERSION_ID="0.1-beta1"
BUILD_ID=rolling
ANSI_COLOR="38;2;23;147;209"
HOME_URL="https://github.com/mmlo/cutefish-arch"
DOCUMENTATION_URL="https://github.com/mmlo/cutefish-arch"
SUPPORT_URL="https://github.com/mmlo/cutefish-arch/issues"
VENDOR_NAME="Arch Linux Port by @mmlo"
VENDOR_URL="https://github.com/mmlo/cutefish-arch"
LOGO=cutefish
EOF

echo "cutefish" | sudo tee "$AIROOTFS/etc/hostname" >/dev/null

# IMPORTANT: Do NOT overwrite /etc/passwd or /etc/group (would delete sddm/dbus/polkitd/etc.!).
# Instead, create live user via sysusers.d + cutefish-live-setup.service BEFORE cutefish-dm.
sudo tee "$AIROOTFS/usr/lib/sysusers.d/cutefish-live.conf" >/dev/null <<'EOF'
u cutefish 1000 "Cutefish Live User" /home/cutefish /bin/zsh
m cutefish wheel
m cutefish video
m cutefish audio
m cutefish input
m cutefish storage
m cutefish network
EOF

# Remove releng's getty@tty1 autologin so cutefish-dm owns tty1 cleanly
sudo rm -rf "$AIROOTFS/etc/systemd/system/getty@tty1.service.d"

# cutefish-dm autologin for the live session (removed automatically by cutefish-installer on target)
sudo tee "$AIROOTFS/etc/cutefish-dm.conf" >/dev/null <<'EOF'
[Autologin]
User=cutefish
Session=cutefish-wayland
Relogin=true
EOF

# Live sudoers (removed automatically by cutefish-installer on target; 99-wheel + cutefish-appcenter stay)
echo "cutefish ALL=(ALL) NOPASSWD: ALL" | sudo tee "$AIROOTFS/etc/sudoers.d/cutefish-live" >/dev/null
sudo chmod 0440 "$AIROOTFS/etc/sudoers.d/cutefish-live"
echo "%wheel ALL=(ALL:ALL) ALL" | sudo tee "$AIROOTFS/etc/sudoers.d/99-wheel" >/dev/null
sudo chmod 0440 "$AIROOTFS/etc/sudoers.d/99-wheel"

# Polkit rule so the live user can run cutefish-installer without password prompt
sudo install -d "$AIROOTFS/etc/polkit-1/rules.d"
sudo tee "$AIROOTFS/etc/polkit-1/rules.d/49-cutefish-installer.rules" >/dev/null <<'RULES'
polkit.addRule(function(action, subject) {
    if (action.id.indexOf("org.cutefish.installer") === 0 &&
        subject.user == "cutefish") {
        return polkit.Result.YES;
    }
});
RULES

# Enable kms + plymouth hooks in the live ISO's own initramfs so the Cutefish + Arch badge splash renders immediately
if [ -f "$AIROOTFS/etc/mkinitcpio.conf.d/archiso.conf" ]; then
    sudo python3 - "$AIROOTFS/etc/mkinitcpio.conf.d/archiso.conf" <<'PY'
import re, sys
from pathlib import Path
p = Path(sys.argv[1])
s = p.read_text()
def add_plymouth(m):
    hooks = m.group(1).split()
    if 'kms' not in hooks:
        idx = hooks.index('udev') + 1 if 'udev' in hooks else 1
        hooks.insert(idx, 'kms')
    if 'plymouth' not in hooks:
        idx = hooks.index('kms') + 1
        hooks.insert(idx, 'plymouth')
    return f"HOOKS=({' '.join(hooks)})"
s = re.sub(r'^HOOKS=\((.*)\)$', add_plymouth, s, flags=re.M)
p.write_text(s)
print("  archiso.conf HOOKS:", [l for l in s.splitlines() if l.startswith("HOOKS=")])
PY
fi

# Clear releng's Arch installation-guide MOTD
sudo rm -f "$AIROOTFS/etc/motd"
sudo touch "$AIROOTFS/etc/motd"

# Live setup script (runs BEFORE display-manager.service so home, dirs & desktop shortcut exist)
sudo tee "$AIROOTFS/usr/local/bin/cutefish-live-setup" >/dev/null <<'SETUP'
#!/bin/bash
set -euo pipefail
LIVE_USER="cutefish"
LIVE_HOME="/home/$LIVE_USER"

if ! id "$LIVE_USER" &>/dev/null; then
    useradd -m -G wheel,video,audio,input,storage,network -s /bin/zsh "$LIVE_USER"
fi
passwd -d "$LIVE_USER" 2>/dev/null || true
usermod -U "$LIVE_USER" 2>/dev/null || true

install -d -o "$LIVE_USER" -g "$LIVE_USER" \
    "$LIVE_HOME" "$LIVE_HOME/Desktop" "$LIVE_HOME/.config" "$LIVE_HOME/.config/cutefish" \
    "$LIVE_HOME/.cache" "$LIVE_HOME/.local" "$LIVE_HOME/.local/share"
if [ ! -f "$LIVE_HOME/.config/cutefish/shell.conf" ] && [ -f /etc/skel/.config/cutefish/shell.conf ]; then
    install -o "$LIVE_USER" -g "$LIVE_USER" -m 644 /etc/skel/.config/cutefish/shell.conf "$LIVE_HOME/.config/cutefish/shell.conf"
fi
# Prevent automatic display blanking / ACPI S3 suspend in the Live ISO session
if [ ! -f "$LIVE_HOME/.config/cutefish/services.conf" ]; then
    cat > "$LIVE_HOME/.config/cutefish/services.conf" <<'SVC'
[Power]
ACPreventSleep=true
ACScreenOff=-1
SVC
fi
# Avoid zsh-newuser-install wizard on first terminal launch (grml-zsh-config provides /etc/skel/.zshrc)
if [ ! -f "$LIVE_HOME/.zshrc" ]; then
    if [ -f /etc/skel/.zshrc ]; then
        install -o "$LIVE_USER" -g "$LIVE_USER" -m 644 /etc/skel/.zshrc "$LIVE_HOME/.zshrc"
    else
        printf '# Cutefish OS default zshrc\nautoload -Uz compinit && compinit\n' > "$LIVE_HOME/.zshrc"
    fi
fi
install -d -o cutefish-greeter -g cutefish-greeter /var/lib/cutefish-greeter 2>/dev/null || true
install -d -m 755 /var/lib/cutefish-dm
install -d -o root -g wheel -m 2775 /Applications
setfacl -m g:wheel:rwx -m d:g:wheel:rwx /Applications 2>/dev/null || true
install -d -o root -g root -m 1777 /Volumes
fc-cache -f 2>/dev/null || true

if [ -f /usr/share/applications/cutefish-installer.desktop ]; then
    cp /usr/share/applications/cutefish-installer.desktop "$LIVE_HOME/Desktop/cutefish-installer.desktop"
    chmod +x "$LIVE_HOME/Desktop/cutefish-installer.desktop"
fi
# Ensure no intermediate directory (such as ~/.config) is left owned by root
chown -R "$LIVE_USER:$LIVE_USER" "$LIVE_HOME"
SETUP
sudo chmod 755 "$AIROOTFS/usr/local/bin/cutefish-live-setup"

sudo tee "$AIROOTFS/usr/lib/systemd/system/cutefish-live-setup.service" >/dev/null <<'SERVICE'
[Unit]
Description=Cutefish OS Live Session Setup
After=systemd-sysusers.service local-fs.target
Before=display-manager.service cutefish-dm.service
ConditionPathExists=!/var/lib/cutefish-live-setup-done

[Service]
Type=oneshot
ExecStart=/usr/local/bin/cutefish-live-setup
ExecStartPost=/usr/bin/touch /var/lib/cutefish-live-setup-done
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
SERVICE

# Enable services via symlinks (official stack: cutefish-dm, NetworkManager, bluetooth, thermald)
sudo install -d "$AIROOTFS/etc/systemd/system/multi-user.target.wants"
sudo ln -sf /usr/lib/systemd/system/cutefish-live-setup.service "$AIROOTFS/etc/systemd/system/multi-user.target.wants/cutefish-live-setup.service"
sudo ln -sf /usr/lib/systemd/system/NetworkManager.service "$AIROOTFS/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
sudo ln -sf /usr/lib/systemd/system/bluetooth.service "$AIROOTFS/etc/systemd/system/multi-user.target.wants/bluetooth.service"
sudo ln -sf /usr/lib/systemd/system/thermald.service "$AIROOTFS/etc/systemd/system/multi-user.target.wants/thermald.service"
sudo ln -sf /usr/lib/systemd/system/cutefish-dm.service "$AIROOTFS/etc/systemd/system/display-manager.service"
sudo ln -sf /usr/lib/systemd/system/graphical.target "$AIROOTFS/etc/systemd/system/default.target"

echo "  ✅ Live session configured"

# ─── Step 6: Customize GRUB (matching official Cutefish nightly ISO) ───
echo ""
echo "▶ [6/9] Customizing GRUB with official Cutefish theme..."

if [ -d /usr/share/grub/themes/cutefish ]; then
    sudo install -d "$PROFILE/grub/themes/cutefish"
    sudo cp -a /usr/share/grub/themes/cutefish/* "$PROFILE/grub/themes/cutefish/"
fi

sudo tee "$PROFILE/grub/grub.cfg" >/dev/null <<'GRUB'
insmod all_video
insmod font
insmod gfxterm
insmod png

set default="0"
set gfxmode=800x600
set gfxpayload=keep

if loadfont unicode; then
    terminal_output gfxterm
fi

if [ -e /boot/grub/themes/cutefish/theme.txt ]; then
    set theme=/boot/grub/themes/cutefish/theme.txt
fi

# Igual à ISO oficial: entra direto no Live com Plymouth; Esc no 1º segundo mostra o menu.
set timeout=1
set timeout_style=hidden

menuentry "Cutefish OS (Arch Linux)" --class linux {
    set gfxpayload=keep
    linux /%INSTALL_DIR%/boot/x86_64/vmlinuz-linux archisobasedir=%INSTALL_DIR% archisolabel=%ARCHISO_LABEL% cow_spacesize=4G quiet loglevel=3 splash plymouth.force-scale=1 nouveau.atomic=1
    initrd /%INSTALL_DIR%/boot/x86_64/initramfs-linux.img
}

menuentry "Cutefish OS — Safe Graphics" --class linux {
    set gfxpayload=keep
    linux /%INSTALL_DIR%/boot/x86_64/vmlinuz-linux archisobasedir=%INSTALL_DIR% archisolabel=%ARCHISO_LABEL% cow_spacesize=4G nomodeset nosplash
    initrd /%INSTALL_DIR%/boot/x86_64/initramfs-linux.img
}

if [ "${grub_platform}" = "efi" ]; then
    menuentry "UEFI Firmware Settings" {
        fwsetup
    }
fi

menuentry "System restart" {
    reboot
}

menuentry "System shutdown" {
    halt
}
GRUB

sudo tee "$PROFILE/grub/loopback.cfg" >/dev/null <<'LOOP'
menuentry "Cutefish OS (Arch Linux)" --class linux {
    set gfxpayload=keep
    linux /%INSTALL_DIR%/boot/x86_64/vmlinuz-linux archisobasedir=%INSTALL_DIR% archisolabel=%ARCHISO_LABEL% img_dev=$imgdevpath img_loop=$isofile cow_spacesize=4G quiet loglevel=3 splash plymouth.force-scale=1 nouveau.atomic=1
    initrd /%INSTALL_DIR%/boot/x86_64/initramfs-linux.img
}
LOOP

echo "  ✅ Boot menu customized"

# ─── Step 7: Update profiledef.sh (auto-preserving +x for ALL executables in airootfs!) ───
echo ""
echo "▶ [7/9] Updating profile definition..."
sudo env CUTEFISH_ISO_VERSION="${CUTEFISH_ISO_VERSION:-}" python3 - "$PROFILE" "$AIROOTFS" <<'PY'
import os, stat, sys
from pathlib import Path

profile = Path(sys.argv[1])
airootfs = Path(sys.argv[2])

perms = {}
# Preserve 0755 for every regular executable file in airootfs (mkarchiso resets unlisted files to 0644!)
for root, dirs, files in os.walk(airootfs):
    for name in files:
        full = Path(root) / name
        if full.is_symlink():
            continue
        mode = full.lstat().st_mode
        if stat.S_ISREG(mode) and (mode & 0o111):
            rel = "/" + full.relative_to(airootfs).as_posix()
            perms[rel] = "0:0:0755"

# Explicit security-sensitive & releng permissions
explicit = {
    "/etc/shadow": "0:0:0400",
    "/etc/gshadow": "0:0:0400",
    "/root": "0:0:0750",
    "/etc/sudoers.d": "0:0:0750",
    "/etc/sudoers.d/cutefish-live": "0:0:0440",
    "/etc/sudoers.d/cutefish-appcenter": "0:0:0440",
    "/etc/sudoers.d/99-wheel": "0:0:0440",
    "/usr/local/bin/cutefish-live-setup": "0:0:0755",
    "/usr/local/lib/cutefish-extras/run-install.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/pacman-wrapper.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/waydroid-helper.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/wine-helper.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/reef-helper.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/appmeta-helper.py": "0:0:0755",
    "/usr/local/lib/cutefish-extras/apk-open.sh": "0:0:0755",
    "/usr/local/lib/cutefish-extras/exe-open.sh": "0:0:0755",
}
for rel, perm in explicit.items():
    if (airootfs / rel.lstrip("/")).exists():
        perms[rel] = perm

lines = [
    '#!/usr/bin/env bash',
    'iso_name="cutefish-arch"',
    'iso_label="CUTEFISH_ARCH_$(date +%Y%m)"',
    'iso_publisher="Cutefish OS (Arch Linux)"',
    'iso_application="Cutefish OS Live/Install Medium"',
    f'iso_version="{os.environ.get("CUTEFISH_ISO_VERSION") or "$(date +%Y.%m.%d)"}"',
    'install_dir="arch"',
    "buildmodes=('iso')",
    'bootmodes=(',
    "    'bios.syslinux.mbr'",
    "    'bios.syslinux.eltorito'",
    "    'uefi-ia32.grub.esp'",
    "    'uefi-x64.grub.esp'",
    "    'uefi-ia32.grub.eltorito'",
    "    'uefi-x64.grub.eltorito'",
    ')',
    'arch="x86_64"',
    'pacman_conf="pacman.conf"',
    'airootfs_image_type="squashfs"',
    "airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')",
    'file_permissions=(',
]
for rel in sorted(perms):
    esc = rel.replace("\\", "\\\\").replace('"', '\\"').replace("$", "\\$")
    lines.append(f'    ["{esc}"]="{perms[rel]}"')
lines.append(')')

(profile / "profiledef.sh").write_text("\n".join(lines) + "\n")
print(f"  profiledef.sh generated with {len(perms)} file_permissions entries")
PY

echo "  ✅ Profile definition updated"

# ─── Step 8: Build the ISO ───
echo ""
echo "▶ [8/9] Building ISO with mkarchiso..."
echo "  This will take 10-25 minutes depending on download speed..."
echo ""

sudo mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"

# ─── Step 9: Verify ───
echo ""
echo "▶ [9/9] Verifying..."
ISO_FILE=$(ls -t "$OUT"/*.iso 2>/dev/null | head -1)
if [ -z "$ISO_FILE" ]; then
    echo "  ❌ ISO not found in $OUT/" >&2
    exit 1
fi

ISO_SIZE=$(du -sh "$ISO_FILE" | cut -f1)
echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  🎉 Cutefish OS (Arch) ISO built successfully!              ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║  File: $(basename "$ISO_FILE")"
echo "║  Size: $ISO_SIZE"
echo "║  Path: $ISO_FILE"
echo "╚══════════════════════════════════════════════════════════════╝"
echo "BUILD_ISO_OK"
