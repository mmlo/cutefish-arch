#!/bin/bash
set -euo pipefail
PW=archuser
echo "===== Dependências de runtime ====="
echo "$PW" | sudo -S pacman -S --needed --noconfirm \
  accountsservice polkit gsettings-desktop-schemas xdg-user-dirs \
  networkmanager bluez upower power-profiles-daemon udisks2 fuse3 \
  pipewire pipewire-pulse wireplumber gnome-keyring xdg-desktop-portal \
  xorg-xwayland adwaita-icon-theme \
  e2fsprogs exfatprogs dosfstools ntfs-3g btrfs-progs xfsprogs
echo RUNTIME_OK
