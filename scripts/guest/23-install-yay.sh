#!/bin/bash
set -uo pipefail
PW=archuser
cd ~/aur
[ -d yay/.git ] || git clone --quiet https://aur.archlinux.org/yay.git
cd yay
makepkg -f --noconfirm || exit 1
echo "$PW" | sudo -S pacman -U --noconfirm ./*.pkg.tar.zst || exit 1
echo 'archuser ALL=(root) NOPASSWD: /usr/bin/pacman, /usr/bin/npm, /usr/bin/yay, /usr/bin/tar, /usr/bin/rm, /usr/bin/mkdir, /usr/bin/ln, /usr/bin/cp, /usr/bin/install, /usr/bin/update-desktop-database' > /tmp/sudoers-new
echo "$PW" | sudo -S cp /tmp/sudoers-new /etc/sudoers.d/cutefish-extras
echo "$PW" | sudo -S chmod 0440 /etc/sudoers.d/cutefish-extras
command -v yay
yay --version | head -n 2
echo YAY_OK
