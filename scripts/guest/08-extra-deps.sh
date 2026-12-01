#!/bin/bash
# Dependências e fontes dos componentes ainda não instalados.
set -euo pipefail
PW=archuser

echo "===== Dependências adicionais ====="
echo "$PW" | sudo -S pacman -S --needed --noconfirm mpv libical rust chromium

echo "===== Clonando repositórios faltantes ====="
cd ~/cutefish
for spec in \
    "qt-plugins https://github.com/cutefishos/qt-plugins.git" \
    "video-player https://github.com/cutefishos/video-player.git" \
    "calendar https://github.com/cutefishos/calendar.git" \
    "cutefish-computer-use https://github.com/cutefishos/cutefish-computer-use.git" \
    "cutefish-dm https://github.com/cutefishos/cutefish-dm.git" \
    "debinstaller https://github.com/cutefishs/debinstaller.git"; do
    set -- $spec
    if [ ! -d "$1/.git" ]; then
        echo "Clonando $1..."
        git clone --quiet "$2" "$1"
    fi
done

echo "===== Módulos ====="
for m in mpv libical libcurl Qt6Core Qt6Gui Qt6Widgets Qt6DBus Qt6Quick librsvg-2.0; do
    printf "%s: " "$m"; pkg-config --modversion "$m" 2>/dev/null || echo FALTA
done
echo EXTRA_DEPS_OK
