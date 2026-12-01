#!/bin/bash
# Prepara o display manager para a sessão Cutefish (executar após o build).
set -euo pipefail
PW=archuser

echo "===== Instalando SDDM ====="
echo "$PW" | sudo -S pacman -S --needed --noconfirm sddm
echo "$PW" | sudo -S systemctl enable sddm.service

echo "===== Sessão Cutefish ====="
ls -l /usr/share/wayland-sessions/cutefish-wayland.desktop
echo "--- PAM do compositor (deve usar system-auth) ---"
head -n 6 /etc/pam.d/cutefish-auth

echo "===== Binários instalados ====="
for b in cutefish-compositor cutefish-session cutefish-filemanager \
         cutefish-settings cutefish-terminal cutefish-screenrecorder; do
    command -v "$b" || echo "FALTANDO: $b"
done
echo LOGIN_READY
