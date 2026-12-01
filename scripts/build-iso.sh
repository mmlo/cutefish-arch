#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# build-iso.sh — Build the CuteFish OS Arch Linux live ISO
# ══════════════════════════════════════════════════════════════════════════════
#
# This script runs on the HOST machine (not inside the VM). It:
#   1. Extracts pre-built CuteFish binaries from the VM into a local repo
#   2. Creates PKGBUILD wrappers for each CuteFish component
#   3. Builds the ISO using archiso (mkarchiso)
#
# Prerequisites:
#   - archiso package installed on host: sudo pacman -S archiso
#   - The CuteFish VM fully built (run all guest/*.sh scripts first)
#   - VM running with SSH access on port 2222
#
# Usage:
#   sudo bash build-iso.sh
#
# Output:
#   ./out/cutefish-os-YYYY.MM.DD-x86_64.iso
# ══════════════════════════════════════════════════════════════════════════════

set -euo pipefail

BASE="$(cd "$(dirname "$0")" && pwd)"
PROFILE="$BASE/archiso-profile"
WORK="$BASE/iso-work"
OUT="$BASE/iso-out"
REPO="$BASE/cutefish-repo"
SSH_CMD="sshpass -p archuser ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 2222 archuser@localhost"
SCP_CMD="sshpass -p archuser scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P 2222"

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║          CuteFish OS — ISO Build Pipeline                   ║"
echo "╚══════════════════════════════════════════════════════════════╝"

# ─── Step 0: Validate prerequisites ───
echo ""
echo "▶ [0/8] Validating prerequisites..."
for cmd in mkarchiso sshpass mksquashfs; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "ERROR: $cmd not found. Install it first." >&2
        echo "  sudo pacman -S archiso sshpass squashfs-tools" >&2
        exit 1
    fi
done
echo "  ✅ All tools available"

# ─── Step 1: Check VM connectivity ───
echo ""
echo "▶ [1/8] Checking VM connectivity..."
if ! $SSH_CMD "echo VM_OK" 2>/dev/null; then
    echo "ERROR: Cannot reach VM on port 2222." >&2
    echo "Start with: bash $BASE/run-vm.sh" >&2
    exit 1
fi
echo "  ✅ VM reachable"

# ─── Step 2: Create a package archive of CuteFish binaries from VM ───
echo ""
echo "▶ [2/8] Packaging CuteFish binaries from VM..."
mkdir -p "$REPO"

# Create a tarball of all CuteFish installed files in the VM
$SSH_CMD 'bash -s' <<'REMOTE_SCRIPT'
set -euo pipefail
PW=archuser

echo "Creating CuteFish package archive..."
STAGE="/tmp/cutefish-pkg-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE"

# Collect all CuteFish installed files
# These were installed via cmake --install to /usr
CUTEFISH_BINS=(
    /usr/bin/cutefish-*
    /usr/bin/cutefish
    /usr/libexec/cutefish-*
    /usr/lib/libcutefish*.so*
    /usr/lib/cutefish/
    /usr/share/cutefish*/
    /usr/share/wayland-sessions/cutefish*.desktop
    /usr/share/dbus-1/*/org.cutefish.*
    /usr/share/polkit-1/actions/org.cutefish.*
    /usr/share/applications/cutefish*.desktop
    /usr/share/applications/cutefish-installer.desktop
    /usr/share/icons/cutefish/
    /usr/share/plymouth/themes/cutefish*/
    /usr/lib/systemd/system/cutefish*.service
    /etc/pam.d/cutefish*
    /etc/xdg/autostart/cutefish*.desktop
)

for pattern in "${CUTEFISH_BINS[@]}"; do
    for f in $pattern; do
        [ -e "$f" ] || continue
        dir="$STAGE$(dirname "$f")"
        mkdir -p "$dir"
        cp -a "$f" "$dir/" 2>/dev/null || true
    done
done

# Also get the extras (run-install.sh, pacman-wrapper.sh)
if [ -d /usr/local/lib/cutefish-extras ]; then
    mkdir -p "$STAGE/usr/local/lib/cutefish-extras"
    cp -a /usr/local/lib/cutefish-extras/* "$STAGE/usr/local/lib/cutefish-extras/"
fi

# Get Inter fonts if installed
if [ -d /usr/share/fonts/inter ]; then
    mkdir -p "$STAGE/usr/share/fonts/inter"
    cp -a /usr/share/fonts/inter/* "$STAGE/usr/share/fonts/inter/"
fi

# Get lzfse library
for f in /usr/lib/liblzfse.so* /usr/lib/liblzfse.a; do
    [ -e "$f" ] && cp -a "$f" "$STAGE/usr/lib/" 2>/dev/null || true
done
for f in /usr/include/lzfse.h; do
    [ -e "$f" ] && { mkdir -p "$STAGE/usr/include"; cp -a "$f" "$STAGE/usr/include/"; } || true
done

# Get libical3 if installed alongside system libical
for f in /usr/lib/libical.so.3*; do
    [ -e "$f" ] && cp -a "$f" "$STAGE/usr/lib/" 2>/dev/null || true
done

# Qt6 plugins built from source
if [ -d /usr/lib/qt6/plugins/platformthemes/libcutefish* ]; then
    mkdir -p "$STAGE/usr/lib/qt6/plugins/platformthemes"
    cp -a /usr/lib/qt6/plugins/platformthemes/libcutefish* "$STAGE/usr/lib/qt6/plugins/platformthemes/" 2>/dev/null || true
fi
for d in /usr/lib/qt6/plugins/*/; do
    for f in "$d"libcutefish*; do
        [ -e "$f" ] || continue
        tgt="$STAGE$(dirname "$f")"
        mkdir -p "$tgt"
        cp -a "$f" "$tgt/"
    done
done

# Create the tarball
cd "$STAGE"
tar czf /tmp/cutefish-binaries.tar.gz .
echo "PACKAGE_SIZE=$(du -sh /tmp/cutefish-binaries.tar.gz | cut -f1)"
echo "PACKAGE_OK"
REMOTE_SCRIPT

echo "  Downloading package archive from VM..."
$SCP_CMD archuser@localhost:/tmp/cutefish-binaries.tar.gz "$REPO/cutefish-binaries.tar.gz"
echo "  ✅ CuteFish binaries packaged ($(du -sh "$REPO/cutefish-binaries.tar.gz" | cut -f1))"

# ─── Step 3: Create a simple PKGBUILD for the cutefish-desktop meta-package ───
echo ""
echo "▶ [3/8] Creating CuteFish PKGBUILD..."
mkdir -p "$REPO/pkgbuild"
cat > "$REPO/pkgbuild/PKGBUILD" <<'PKGBUILD_EOF'
# Maintainer: CuteFish OS Builder
pkgname=cutefish-desktop
pkgver=1.0
pkgrel=1
pkgdesc="CuteFish Desktop Environment — complete package (compositor, settings, apps)"
arch=('x86_64')
url="https://cutefishos.com"
license=('BSD-3-Clause')
depends=(
    'wayland' 'wayland-protocols' 'mesa' 'libdrm' 'libglvnd'
    'libxkbcommon' 'libinput' 'seatd' 'xorg-xwayland'
    'qt6-base' 'qt6-declarative'
    'pipewire' 'pipewire-pulse' 'wireplumber'
    'accountsservice' 'polkit' 'networkmanager' 'bluez'
    'upower' 'power-profiles-daemon' 'udisks2' 'fuse3'
    'gnome-keyring' 'xdg-desktop-portal'
    'fontconfig' 'freetype2' 'harfbuzz' 'icu'
    'libpng' 'libjpeg-turbo' 'zlib' 'libwebp' 'libtiff'
    'libheif' 'libjxl' 'ffmpeg' 'libva' 'libarchive'
    'libmtp' 'librsvg'
    'gsettings-desktop-schemas' 'xdg-user-dirs'
    'adwaita-icon-theme'
)
optdepends=(
    'sddm: Display manager with autologin support'
    'plymouth: Boot splash screen'
    'nodejs: Required for AI tool installations'
    'npm: Required for AI tool installations'
)
source=("cutefish-binaries.tar.gz")
sha256sums=('SKIP')

package() {
    cp -a "$srcdir"/* "$pkgdir/" 2>/dev/null || true
    # Remove source dir artifacts
    rm -f "$pkgdir/cutefish-binaries.tar.gz"
}
PKGBUILD_EOF

# Build the package
echo "  Building cutefish-desktop package..."
cd "$REPO/pkgbuild"
cp "$REPO/cutefish-binaries.tar.gz" .
makepkg -f --skipchecksums --skipinteg 2>&1 | tail -5
echo "  ✅ Package built"

# ─── Step 4: Also build cutefish-installer package ───
echo ""
echo "▶ [4/8] Creating CuteFish Installer package..."
mkdir -p "$REPO/pkgbuild-installer"
cat > "$REPO/pkgbuild-installer/PKGBUILD" <<'PKGBUILD_EOF'
pkgname=cutefish-installer
pkgver=1.0
pkgrel=1
pkgdesc="CuteFish OS Installer"
arch=('x86_64')
url="https://cutefishos.com"
license=('BSD-3-Clause')
depends=('cutefish-desktop' 'parted' 'e2fsprogs' 'dosfstools' 'grub' 'efibootmgr')
source=("cutefish-binaries.tar.gz")
sha256sums=('SKIP')

package() {
    # Installer binaries are already in the main tarball
    install -d "$pkgdir/usr/bin"
    install -d "$pkgdir/usr/libexec"
    for f in cutefish-installer cutefish-installer-service; do
        [ -f "$srcdir/usr/bin/$f" ] && install -Dm755 "$srcdir/usr/bin/$f" "$pkgdir/usr/bin/$f"
        [ -f "$srcdir/usr/libexec/$f" ] && install -Dm755 "$srcdir/usr/libexec/$f" "$pkgdir/usr/libexec/$f"
    done
}
PKGBUILD_EOF
cp "$REPO/cutefish-binaries.tar.gz" "$REPO/pkgbuild-installer/"
cd "$REPO/pkgbuild-installer"
makepkg -f --skipchecksums --skipinteg 2>&1 | tail -3
echo "  ✅ Installer package built"

# ─── Step 5: Create local pacman repository ───
echo ""
echo "▶ [5/8] Creating local pacman repository..."
mkdir -p /tmp/cutefish-repo
cp "$REPO"/pkgbuild/*.pkg.tar.zst /tmp/cutefish-repo/ 2>/dev/null || true
cp "$REPO"/pkgbuild-installer/*.pkg.tar.zst /tmp/cutefish-repo/ 2>/dev/null || true
cd /tmp/cutefish-repo
repo-add cutefish.db.tar.gz *.pkg.tar.zst
echo "  ✅ Local repository created"

# ─── Step 6: Prepare the archiso profile ───
echo ""
echo "▶ [6/8] Preparing archiso profile..."

# Copy extras into airootfs
cp "$BASE/extras/run-install.sh" \
   "$PROFILE/airootfs/usr/local/lib/cutefish-extras/" 2>/dev/null || true
cp "$BASE/extras/pacman-wrapper.sh" \
   "$PROFILE/airootfs/usr/local/lib/cutefish-extras/" 2>/dev/null || true

# Add cutefish-desktop to packages list if not already there
if ! grep -q '^cutefish-desktop$' "$PROFILE/packages.x86_64"; then
    echo "" >> "$PROFILE/packages.x86_64"
    echo "# CuteFish Desktop (from local repo)" >> "$PROFILE/packages.x86_64"
    echo "cutefish-desktop" >> "$PROFILE/packages.x86_64"
fi

echo "  ✅ Profile prepared"

# ─── Step 7: Build the ISO ───
echo ""
echo "▶ [7/8] Building ISO with mkarchiso..."
echo "  This will take several minutes..."
rm -rf "$WORK" "$OUT"
mkdir -p "$WORK" "$OUT"

mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE" 2>&1 | tail -20

# ─── Step 8: Verify ───
echo ""
echo "▶ [8/8] Verifying ISO..."
ISO_FILE=$(ls "$OUT"/*.iso 2>/dev/null | head -1)
if [ -z "$ISO_FILE" ]; then
    echo "  ❌ ISO not found in $OUT/" >&2
    exit 1
fi
ISO_SIZE=$(du -sh "$ISO_FILE" | cut -f1)

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  🎉 CuteFish OS ISO built successfully!                    ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║                                                            ║"
echo "║  File: $(basename "$ISO_FILE")"
echo "║  Size: $ISO_SIZE"
echo "║  Path: $ISO_FILE"
echo "║                                                            ║"
echo "║  Test with:                                                ║"
echo "║    bash test-iso.sh                                        ║"
echo "║                                                            ║"
echo "║  Write to USB:                                             ║"
echo "║    sudo dd if=$ISO_FILE of=/dev/sdX bs=4M status=progress  ║"
echo "║                                                            ║"
echo "╚══════════════════════════════════════════════════════════════╝"
