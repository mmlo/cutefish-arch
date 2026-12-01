#!/bin/bash
# Instala libical3 do AUR e compila o calendar contra a API 3.
set -uo pipefail
PW=archuser
export PATH="/usr/lib/qt6/bin:$PATH"

cd ~/aur
if [ ! -d libical3/.git ]; then
    git clone --quiet https://aur.archlinux.org/libical3.git
fi
cd libical3
echo "$PW" | sudo -S -v
echo "$PW" | sudo -S pacman -S --needed --noconfirm \
    gtk-doc doxygen vala gobject-introspection python-gobject || exit 1
makepkg -f --noconfirm || { echo FALHOU_LIBICAL3; exit 1; }
echo "$PW" | sudo -S pacman -U --noconfirm ./*.pkg.tar.zst || exit 1

export PKG_CONFIG_PATH="/usr/lib/libical3/pkgconfig:${PKG_CONFIG_PATH:-}"
echo "libical: $(pkg-config --modversion libical)"

cd ~/cutefish
cmake -S calendar -B build/calendar \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF || exit 1
cmake --build build/calendar --parallel 2 || { echo FALHOU_CALENDAR; exit 1; }
echo "$PW" | sudo -S cmake --install build/calendar || exit 1

# Componentes restantes (não dependeram do libical)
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
