#!/bin/bash
# Compila os componentes opcionais restantes para igualar o Cutefish original.
set -uo pipefail
PW=archuser
export PATH="/usr/lib/qt6/bin:$PATH"
cd ~/cutefish

build_repo() {
    local repo="$1"
    [ -d "$repo" ] || { echo "SEM REPO: $repo"; return 0; }
    echo "===== CONFIG $repo $(date +%H:%M:%S) ====="
    cmake -S "$repo" -B "build/$repo" \
        -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF || return 1
    echo "===== BUILD $repo $(date +%H:%M:%S) ====="
    cmake --build "build/$repo" --parallel 2 || return 1
    echo "===== INSTALL $repo $(date +%H:%M:%S) ====="
    echo "$PW" | sudo -S cmake --install "build/$repo" || return 1
}

for repo in qt-plugins video-player calendar cutefish-dm; do
    build_repo "$repo" || { echo "FALHOU: $repo"; exit 1; }
done

# O debinstaller é um app legado da distro Debian (repo arquivado).
build_repo debinstaller || echo "FALHOU: debinstaller (opcional, específico de Debian)"

echo "EXTRA_BUILD_OK $(date +%H:%M:%S)"
