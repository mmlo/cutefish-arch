#!/bin/bash
# Configuração executada dentro do chroot. $1 = UUID da partição root.
set -euo pipefail
UUID="$1"

echo "==> Fuso horário, locale e hostname"
ln -sf /usr/share/zoneinfo/America/Sao_Paulo /etc/localtime
hwclock --systohc || true
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
echo "KEYMAP=us" > /etc/vconsole.conf
echo "arch-cutefish" > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   arch-cutefish.localdomain   arch-cutefish
EOF

echo "==> Usuários e sudo"
echo "root:root" | chpasswd
useradd -m -G wheel -s /bin/bash archuser
echo "archuser:archuser" | chpasswd
echo "%wheel ALL=(ALL:ALL) ALL" > /etc/sudoers.d/99-wheel
chmod 0440 /etc/sudoers.d/99-wheel

echo "==> Serviços"
systemctl enable NetworkManager
systemctl enable sshd
systemctl enable serial-getty@ttyS0.service

echo "==> systemd-boot (UEFI)"
bootctl install
cat > /boot/loader/loader.conf <<'EOF'
default  arch.conf
timeout  5
console-mode max
editor   no
EOF
cat > /boot/loader/entries/arch.conf <<EOF
title   Arch Linux
linux   /vmlinuz-linux
initrd  /initramfs-linux.img
options root=UUID=$UUID rw console=ttyS0,115200n8
EOF

echo "==> Configuração concluída"
