#!/bin/bash
# Instala lzfse do AUR (necessário para o filemanager do Cutefish).
set -euo pipefail
PW=archuser
mkdir -p ~/aur
cd ~/aur
if [ ! -d lzfse/.git ]; then
    git clone --quiet https://aur.archlinux.org/lzfse.git
fi
cd lzfse
makepkg -sf --noconfirm
echo "$PW" | sudo -S pacman -U --noconfirm ./*.pkg.tar.zst
echo "lzfse.h: $(ls /usr/include/lzfse.h 2>/dev/null || echo FALTANDO)"
echo LZFSE_OK
