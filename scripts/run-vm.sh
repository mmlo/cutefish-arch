#!/bin/bash
# Inicia a VM Arch já instalada (uso geral / próximos passos com Cutefish).
set -euo pipefail

BASE=/home/mmlo/Downloads/cutefish/vm-arch
DISK="$BASE/arch.qcow2"
VARS="$BASE/OVMF_VARS.fd"

[ -f "$DISK" ] || { echo "Disco não encontrado: $DISK" >&2; exit 1; }
[ -f "$VARS" ] || cp /usr/share/edk2/ovmf/OVMF_VARS.fd "$VARS"

export GDK_BACKEND=x11
exec qemu-system-x86_64 \
    -name arch-cutefish \
    -enable-kvm \
    -m 4096 \
    -smp 4 \
    -machine q35 \
    -cpu host \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/ovmf/OVMF_CODE.fd \
    -drive if=pflash,format=raw,file="$VARS" \
    -drive file="$DISK",if=virtio,cache=none \
    -netdev user,id=n0,hostfwd=tcp::2222-:22 \
    -device virtio-net-pci,netdev=n0 \
    -usb -device usb-tablet \
    -vga qxl -display gtk \
    -monitor unix:/tmp/arch-cutefish-monitor.sock,server,nowait \
    -serial stdio
