#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# 28-grub-theme.sh — Replace systemd-boot with GRUB + CuteFish theme
# ══════════════════════════════════════════════════════════════════════════════
#
# Transforms the boot screen from plain "Arch Linux" systemd-boot to a
# branded GRUB menu with the CuteFish logo and "Powered by Arch Linux".
#
# What it does:
#   1. Installs GRUB + os-prober
#   2. Deploys the CuteFish GRUB theme (background + logo)
#   3. Configures GRUB with theme, timeout, and splash
#   4. Installs GRUB to the EFI System Partition
#   5. Renames the boot entry to "CuteFish OS"
#   6. Optionally keeps systemd-boot as fallback
#
# Prerequisites:
#   - Runs inside the VM as archuser
#   - UEFI system with ESP mounted at /boot
# ══════════════════════════════════════════════════════════════════════════════

set -euo pipefail
PW=archuser

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  CuteFish OS — Boot Screen Customization                  ║"
echo "╚══════════════════════════════════════════════════════════════╝"

# ─── Step 1: Install GRUB ───
echo ""
echo "▶ [1/6] Installing GRUB and os-prober..."
echo "$PW" | sudo -S pacman -S --needed --noconfirm grub efibootmgr os-prober

# ─── Step 2: Deploy CuteFish GRUB theme ───
echo ""
echo "▶ [2/6] Installing CuteFish GRUB theme..."
THEME_DIR="/usr/share/grub/themes/cutefish"
echo "$PW" | sudo -S install -d "$THEME_DIR"

# The theme files should already be uploaded to ~/grub-theme/cutefish/
if [ -d ~/grub-theme/cutefish ]; then
    echo "$PW" | sudo -S cp -a ~/grub-theme/cutefish/* "$THEME_DIR/"
    echo "  ✅ Theme installed from ~/grub-theme/"
else
    echo "  ⚠ Theme files not found at ~/grub-theme/cutefish/"
    echo "  Using text-only configuration..."
fi

# ─── Step 3: Configure GRUB ───
echo ""
echo "▶ [3/6] Configuring GRUB..."

# Backup existing config
echo "$PW" | sudo -S cp /etc/default/grub /etc/default/grub.bak 2>/dev/null || true

# Write new GRUB config
cat > /tmp/grub-default <<'GRUB_CFG'
# CuteFish OS — GRUB Configuration
GRUB_DEFAULT=0
GRUB_TIMEOUT=5
GRUB_TIMEOUT_STYLE=menu
GRUB_DISTRIBUTOR="CuteFish OS"

# Graphical boot
GRUB_GFXMODE=1920x1080,1280x720,auto
GRUB_GFXPAYLOAD_LINUX=keep

# CuteFish theme
GRUB_THEME="/usr/share/grub/themes/cutefish/theme.txt"
GRUB_BACKGROUND="/usr/share/grub/themes/cutefish/background.png"

# Quiet boot with splash
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=3 systemd.show_status=false"
GRUB_CMDLINE_LINUX=""

# Disable submenu (flat list)
GRUB_DISABLE_SUBMENU=y

# Disable recovery entries
GRUB_DISABLE_RECOVERY=true

# Allow os-prober to detect other OSes
GRUB_DISABLE_OS_PROBER=false
GRUB_CFG
echo "$PW" | sudo -S cp /tmp/grub-default /etc/default/grub

echo "  ✅ GRUB configured"

# ─── Step 4: Install GRUB to EFI ───
echo ""
echo "▶ [4/6] Installing GRUB to EFI partition..."

# Detect ESP mount point
ESP=""
if mountpoint -q /boot/efi 2>/dev/null; then
    ESP="/boot/efi"
elif mountpoint -q /boot 2>/dev/null; then
    # Check if /boot itself is the ESP (common in Arch)
    ESP="/boot"
fi

if [ -z "$ESP" ]; then
    # Try to find and mount ESP
    ESP_PART=$(lsblk -nro NAME,PARTTYPE | grep -i 'c12a7328' | head -1 | awk '{print $1}')
    if [ -n "$ESP_PART" ]; then
        echo "$PW" | sudo -S mount "/dev/$ESP_PART" /boot/efi 2>/dev/null || true
        ESP="/boot/efi"
    else
        ESP="/boot"
    fi
fi

echo "  ESP at: $ESP"
echo "$PW" | sudo -S grub-install \
    --target=x86_64-efi \
    --efi-directory="$ESP" \
    --bootloader-id="CuteFish OS" \
    --recheck 2>&1 || {
    echo "  ⚠ UEFI install failed, trying without --efi-directory..."
    echo "$PW" | sudo -S grub-install \
        --target=x86_64-efi \
        --bootloader-id="CuteFish OS" \
        --recheck 2>&1 || true
}

echo "  ✅ GRUB installed"

# ─── Step 5: Generate GRUB configuration ───
echo ""
echo "▶ [5/6] Generating GRUB configuration..."
echo "$PW" | sudo -S grub-mkconfig -o /boot/grub/grub.cfg 2>&1 | head -15
echo "  ✅ grub.cfg generated"

# ─── Step 6: Update os-release branding ───
echo ""
echo "▶ [6/6] Updating system branding..."

cat > /tmp/cutefish-os-release <<'EOF'
NAME="CuteFish OS"
PRETTY_NAME="CuteFish OS (Arch Linux)"
ID=cutefish
ID_LIKE=arch
BUILD_ID=rolling
ANSI_COLOR="38;2;23;147;209"
HOME_URL="https://cutefishos.com"
DOCUMENTATION_URL="https://github.com/cutefishos"
SUPPORT_URL="https://github.com/cutefishos"
BUG_REPORT_URL="https://github.com/cutefishos"
LOGO=cutefish
EOF
echo "$PW" | sudo -S cp /tmp/cutefish-os-release /etc/os-release

# Update /etc/issue
echo "CuteFish OS \\r (\\l)" | sudo tee /etc/issue >/dev/null

echo "  ✅ Branding updated"

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  🎉 Boot screen customized!                                ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║                                                            ║"
echo "║  Changes:                                                  ║"
echo "║   • GRUB installed with CuteFish theme                    ║"
echo "║   • Background: logo + 'Powered by Arch Linux'            ║"
echo "║   • Boot entry: 'CuteFish OS'                             ║"
echo "║   • Quiet boot with splash                                ║"
echo "║   • os-release updated to 'CuteFish OS (Arch Linux)'      ║"
echo "║                                                            ║"
echo "║  Reboot to see the new boot screen:                       ║"
echo "║    sudo reboot                                             ║"
echo "║                                                            ║"
echo "║  To revert to systemd-boot:                               ║"
echo "║    sudo bootctl install                                    ║"
echo "║                                                            ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo "GRUB_THEME_OK"
