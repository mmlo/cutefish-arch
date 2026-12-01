#!/bin/bash
set -uo pipefail
PW=archuser
cd ~/cutefish
export PKG_CONFIG_PATH="/usr/lib/libical3/pkgconfig:${PKG_CONFIG_PATH:-}"

echo "PC: $(pkg-config --cflags --libs libical)"
rm -rf build/calendar
cmake -S calendar -B build/calendar \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF || exit 1
cmake --build build/calendar --parallel 2 || { echo FALHOU_CALENDAR; exit 1; }
echo "$PW" | sudo -S cmake --install build/calendar || exit 1

for repo in cutefish-dm debinstaller; do
    [ -d "$repo" ] || continue
    echo "===== $repo ====="
    if cmake -S "$repo" -B "build/$repo" \
        -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
        && cmake --build "build/$repo" --parallel 2 \
        && echo "$PW" | sudo -S cmake --install "build/$repo"; then
        echo "$repo OK"
    else
        echo "$repo FALHOU (opcional)"
    fi
done
echo EXTRA_FINAL_OK
