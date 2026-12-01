#!/bin/bash
# Wrapper script for pacman operations from App Center.
# Handles sync DB bootstrap on fresh installs, keyring safety, and protects essential packages.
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
    sddm cutefish-dm networkmanager openssh
)

is_protected() {
    local pkg="$1"
    for p in "${PROTECTED[@]}"; do
        [[ "$pkg" == "$p" ]] && return 0
    done
    return 1
}

ensure_keyring() {
    if [ ! -f /etc/pacman.d/gnupg/trustdb.gpg ]; then
        if systemctl is-active --quiet pacman-init.service 2>/dev/null; then
            echo "Waiting for pacman keyring initialization..."
            for _ in $(seq 1 30); do
                [ -f /etc/pacman.d/gnupg/trustdb.gpg ] && break
                sleep 1
            done
        fi
        if [ ! -f /etc/pacman.d/gnupg/trustdb.gpg ]; then
            echo "Initializing Arch Linux pacman keyring..."
            /usr/bin/pacman-key --init
            /usr/bin/pacman-key --populate archlinux
        fi
    fi
}

ensure_sync_db() {
    local need_sync=0
    [ -f /var/lib/pacman/sync/core.db ] || need_sync=1
    [ -f /var/lib/pacman/sync/extra.db ] || need_sync=1
    if grep -qE '^\[multilib\]' /etc/pacman.conf 2>/dev/null && [ ! -f /var/lib/pacman/sync/multilib.db ]; then
        need_sync=1
    fi
    if [ "$need_sync" = "1" ]; then
        echo "Synchronizing Arch Linux package databases (first run)..."
        /usr/bin/pacman -Sy --noconfirm
    fi
}

case "$ACTION" in
    sync)
        ensure_keyring
        ensure_sync_db
        ;;
    install)
        ensure_keyring
        # Full sync+upgrade prevents partial upgrades on Arch Linux and downloads missing sync DBs
        exec /usr/bin/pacman -Syu --needed --noconfirm "$@"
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
        ensure_keyring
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
    waydroid-restart)
        /usr/bin/systemctl restart waydroid-container.service
        ;;
    waydroid-force-stop)
        pkg="${1:-}"
        if [[ ! "$pkg" =~ ^[a-zA-Z0-9._]+$ ]]; then
            echo "ERROR: Invalid Android package '$pkg'" >&2
            exit 1
        fi
        /usr/bin/waydroid shell am force-stop "$pkg" >/dev/null 2>&1 || true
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
        /usr/bin/rm -f /usr/share/applications/cutefish-apk-installer.desktop
        /usr/bin/update-desktop-database /usr/share/applications 2>/dev/null || true
        ;;
    register-apk-mime)
        cat > /usr/share/applications/cutefish-apk-installer.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=Install Android App (Waydroid)
Name[pt_BR]=Instalar App Android (Waydroid)
Comment=Install .apk packages into Waydroid
Exec=/usr/local/lib/cutefish-extras/apk-open.sh %f
Icon=/usr/share/cutefish-settings/appcenter/icons/waydroid.png
MimeType=application/vnd.android.package-archive;
NoDisplay=true
Terminal=false
DESK
        /usr/bin/chmod 644 /usr/share/applications/cutefish-apk-installer.desktop
        /usr/bin/update-desktop-database /usr/share/applications 2>/dev/null || true
        ;;
    unregister-apk-mime)
        /usr/bin/rm -f /usr/share/applications/cutefish-apk-installer.desktop
        /usr/bin/update-desktop-database /usr/share/applications 2>/dev/null || true
        ;;
    register-exe-mime)
        cat > /usr/share/applications/cutefish-exe-runner.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=Run Windows Application (Wine)
Name[pt_BR]=Executar Aplicativo Windows (Wine)
Comment=Run or install Windows .exe and .msi files via Wine
Exec=/usr/local/lib/cutefish-extras/exe-open.sh %f
Icon=/usr/share/cutefish-settings/appcenter/icons/windows-11.png
MimeType=application/x-ms-dos-executable;application/vnd.microsoft.portable-executable;application/x-msdownload;application/x-dosexec;application/x-msi;
NoDisplay=true
Terminal=false
DESK
        /usr/bin/chmod 644 /usr/share/applications/cutefish-exe-runner.desktop
        /usr/bin/update-desktop-database /usr/share/applications 2>/dev/null || true
        ;;
    unregister-exe-mime)
        /usr/bin/rm -f /usr/share/applications/cutefish-exe-runner.desktop
        /usr/bin/update-desktop-database /usr/share/applications 2>/dev/null || true
        ;;
    query)
        exec /usr/bin/pacman -Q "$@"
        ;;
    search)
        ensure_sync_db >/dev/null 2>&1 || true
        exec env LC_ALL=C /usr/bin/pacman -Ss "$@"
        ;;
    *)
        echo "ERROR: Unknown action '$ACTION'. Allowed: sync, install, remove, upgrade, query, search" >&2
        exit 1
        ;;
esac
