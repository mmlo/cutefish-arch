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
