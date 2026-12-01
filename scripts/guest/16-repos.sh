#!/bin/bash
# Completa os repositórios faltantes e corrige o 1Password (chave oficial).
set -uo pipefail
PW=archuser
cd ~/cutefish

echo "===== Clonando repositórios faltantes ====="
for r in cutefish cutefish-installer cutefish-webkit packaging plymouth-theme; do
    [ -d "$r/.git" ] || git clone --quiet "https://github.com/cutefishos/$r.git"
done

echo "===== 1Password: importar chave oficial ====="
gpg --keyserver keyserver.ubuntu.com --recv-keys AC2D62742012EA22 || \
gpg --keyserver hkps://keys.openpgp.org --recv-keys AC2D62742012EA22 || true
cd ~/aur/1password
makepkg -f --noconfirm && echo "$PW" | sudo -S pacman -U --noconfirm ./*.pkg.tar.zst

echo "===== cutefish-installer ====="
cd ~/cutefish
rm -rf build/cutefish-installer
cmake -S cutefish-installer -B build/cutefish-installer \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF || echo INSTALLER_CONFIG_FALHOU
cmake --build build/cutefish-installer --parallel 2 || echo INSTALLER_BUILD_FALHOU
echo "$PW" | sudo -S cmake --install build/cutefish-installer || echo INSTALLER_INSTALL_FALHOU

echo "===== Plymouth theme ====="
cd ~/cutefish/plymouth-theme
find . -maxdepth 2 -type d | head -n 20
echo "$PW" | sudo -S install -d /usr/share/plymouth/themes
for d in cutefish-logo cutefish-text; do
    [ -d "$d" ] && echo "$PW" | sudo -S cp -a "$d" /usr/share/plymouth/themes/
done

echo "===== Verificação ====="
for r in cutefish cutefish-installer cutefish-webkit packaging plymouth-theme; do
    printf "%-22s " "$r"; [ -d ~/cutefish/$r/.git ] && echo OK || echo FALTA
done
command -v cutefish-installer || true
command -v 1password || true
echo REPOS_OK
