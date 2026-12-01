#!/bin/bash
# Instalação automatizada do Arch Linux dentro da VM (executada no live ISO).
set -euo pipefail
exec > >(tee /tmp/arch-install.log) 2>&1

echo "=== Instalação automatizada do Arch Linux ==="

DISK=/dev/vda

# ---------------------------------------------------------------- rede
IFACE=""
for d in /sys/class/net/*; do
    n="$(basename "$d")"
    [ "$n" = "lo" ] && continue
    IFACE="$n"
    break
done
echo "Interface de rede: $IFACE"
ip link set "$IFACE" up
if ! ip -4 addr show dev "$IFACE" | grep -q inet; then
    dhcpcd "$IFACE" &
    for i in $(seq 1 30); do
        ip -4 addr show dev "$IFACE" | grep -q inet && break
        sleep 1
    done
fi
ip -4 addr show dev "$IFACE"
timeout 20 ping -c 2 archlinux.org || true

# ------------------------------------------------------------ disco
echo "Particionando $DISK (GPT + EFI + root)"
wipefs -a "$DISK" || true
parted -s "$DISK" mklabel gpt \
    mkpart EFI fat32 1MiB 513MiB set 1 esp on \
    mkpart root ext4 513MiB 100%
partprobe "$DISK" || true
sleep 2

mkfs.fat -F32 "${DISK}1"
mkfs.ext4 -F "${DISK}2"

mount "${DISK}2" /mnt
mkdir -p /mnt/boot
mount "${DISK}1" /mnt/boot

# ----------------------------------------------------------- pacotes
echo "Instalando base do sistema..."
pacstrap -K /mnt base linux linux-firmware vim nano networkmanager \
    openssh sudo parted e2fsprogs dosfstools

genfstab -U /mnt >> /mnt/etc/fstab

ROOT_UUID="$(blkid -s UUID -o value "${DISK}2")"
cp /tmp/configure.sh /mnt/root/configure.sh

echo "Configurando o sistema (UUID root=$ROOT_UUID)..."
arch-chroot /mnt /bin/bash /root/configure.sh "$ROOT_UUID"

umount -R /mnt
sync
echo "=== INSTALAÇÃO CONCLUÍDA ==="
