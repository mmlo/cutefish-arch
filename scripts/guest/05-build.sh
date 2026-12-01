#!/bin/bash
# Compila e instala os componentes do Cutefish na ordem exigida pelo building.md.
set -euo pipefail
PW=archuser
cd ~/cutefish

REPOS="cutefish-toolkit cutefish-framework icons cutefish-core \
filemanager terminal xdg-desktop-portal-cutefish settings \
system-monitor text-editor calculator clock disk-utility preview \
cutefish-compositor wallpapers"

for repo in $REPOS; do
    [ -d "$repo" ] || continue
    echo "===== CONFIG $repo $(date +%H:%M:%S) ====="
    cmake -S "$repo" -B "build/$repo" \
        -DCMAKE_INSTALL_PREFIX=/usr \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_TESTING=OFF || { echo "FALHOU CONFIG: $repo"; exit 1; }

    echo "===== BUILD $repo $(date +%H:%M:%S) ====="
    cmake --build "build/$repo" --parallel 2 || { echo "FALHOU BUILD: $repo"; exit 1; }

    echo "===== INSTALL $repo $(date +%H:%M:%S) ====="
    echo "$PW" | sudo -S cmake --install "build/$repo" || { echo "FALHOU INSTALL: $repo"; exit 1; }
done

echo "BUILD_ALL_OK $(date +%H:%M:%S)"
