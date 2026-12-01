#!/bin/bash
# Reconstrói o compositor do zero (o build anterior foi interrompido pelo reboot)
# e instala os wallpapers, que ficaram pendentes.
set -euo pipefail
PW=archuser
cd ~/cutefish

echo "===== Limpando build do compositor ====="
rm -rf build/cutefish-compositor

echo "===== CONFIG cutefish-compositor $(date +%H:%M:%S) ====="
cmake -S cutefish-compositor -B build/cutefish-compositor \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_TESTING=OFF

echo "===== BUILD cutefish-compositor $(date +%H:%M:%S) ====="
cmake --build build/cutefish-compositor --parallel 2

echo "===== INSTALL cutefish-compositor $(date +%H:%M:%S) ====="
echo "$PW" | sudo -S cmake --install build/cutefish-compositor

echo "===== INSTALL wallpapers $(date +%H:%M:%S) ====="
if [ -d build/wallpapers ]; then
    echo "$PW" | sudo -S cmake --install build/wallpapers
else
    cmake -S wallpapers -B build/wallpapers \
        -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
    cmake --build build/wallpapers --parallel 2
    echo "$PW" | sudo -S cmake --install build/wallpapers
fi

echo "COMPOSITOR_OK $(date +%H:%M:%S)"
