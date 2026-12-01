#!/bin/bash
# Wrapper script for pacman operations from App Center.
# Only allows safe install (-S) and remove (-Rns) operations.
# Blocks dangerous operations and protects essential system packages.
set -euo pipefail

ACTION="${1:-}"
shift || true

# Essential packages that cannot be removed via App Center
PROTECTED=(
    base linux linux-firmware systemd glibc gcc-libs bash
    coreutils filesystem util-linux shadow procps-ng
    pacman archlinux-keyring systemd-sysvcompat
    cutefish-toolkit cutefish-framework cutefish-compositor
    cutefish-core cutefish-settings cutefish-icons
    sddm networkmanager openssh
)

is_protected() {
    local pkg="$1"
    for p in "${PROTECTED[@]}"; do
        [[ "$pkg" == "$p" ]] && return 0
    done
    return 1
}

case "$ACTION" in
    install)
        exec /usr/bin/pacman -S --needed --noconfirm "$@"
        ;;
    remove)
        for pkg in "$@"; do
            if is_protected "$pkg"; then
                echo "ERROR: Cannot remove essential system package '$pkg'" >&2
                exit 1
            fi
        done
        exec /usr/bin/pacman -Rns --noconfirm "$@"
        ;;
    upgrade)
        exec /usr/bin/pacman -Syu --noconfirm
        ;;
    docker-setup)
        local_user="${1:-}"
        if [[ ! "$local_user" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
            echo "ERROR: Invalid username '$local_user'" >&2
            exit 1
        fi
        /usr/bin/systemctl enable --now docker.service
        /usr/bin/usermod -aG docker "$local_user"
        ;;
    waydroid-setup)
        # Initialize Waydroid with official VANILLA LineageOS image (no Play Protect nag;
        # users can install Aurora Store + F-Droid + official APKs right from App Center).
        if [ ! -f /var/lib/waydroid/waydroid.cfg ]; then
            echo "Initializing Waydroid Android image (this downloads ~1 GB once)..."
            /usr/bin/waydroid init -s VANILLA -f
        fi
        /usr/bin/systemctl enable --now waydroid-container.service
        ;;
    waydroid-start)
        /usr/bin/systemctl start waydroid-container.service
        ;;
    waydroid-uninstall)
        pkg="${1:-}"
        if [[ ! "$pkg" =~ ^[a-zA-Z0-9._]+$ ]]; then
            echo "ERROR: Invalid Android package '$pkg'" >&2
            exit 1
        fi
        /usr/bin/waydroid shell pm uninstall "$pkg"
        ;;
    waydroid-remove)
        /usr/bin/systemctl stop waydroid-container.service 2>/dev/null || true
        /usr/bin/systemctl disable waydroid-container.service 2>/dev/null || true
        if /usr/bin/pacman -Qi waydroid >/dev/null 2>&1; then
            /usr/bin/pacman -Rns --noconfirm waydroid
        fi
        /usr/bin/rm -rf /var/lib/waydroid /etc/waydroid-extra
        ;;
    query)
        exec /usr/bin/pacman -Q "$@"
        ;;
    search)
        exec /usr/bin/pacman -Ss "$@"
        ;;
    *)
        echo "ERROR: Unknown action '$ACTION'. Allowed: install, remove, upgrade, query, search" >&2
        exit 1
        ;;
esac
