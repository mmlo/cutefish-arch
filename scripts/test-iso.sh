#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# test-iso.sh — Boot the generated CuteFish OS ISO in QEMU for testing
# ══════════════════════════════════════════════════════════════════════════════
set -euo pipefail

BASE="$(cd "$(dirname "$0")" && pwd)"
ISO=$(ls "$BASE/iso-out"/*.iso 2>/dev/null | head -1)

if [ -z "$ISO" ]; then
    echo "ERROR: No ISO found in $BASE/iso-out/" >&2
    echo "Run build-iso.sh first." >&2
    exit 1
fi

echo "Testing ISO: $(basename "$ISO")"
echo "Size: $(du -sh "$ISO" | cut -f1)"
echo ""
echo "Controls:"
echo "  Ctrl+Alt+G  — release mouse grab"
echo "  Ctrl+Alt+F  — toggle fullscreen"
echo "  Ctrl+Alt+Q  — quit"
echo ""

# Create a temporary disk for the installer to use
TESTDISK="$BASE/test-install.qcow2"
if [ ! -f "$TESTDISK" ]; then
    echo "Creating 40GB test disk for install target..."
    qemu-img create -f qcow2 "$TESTDISK" 40G
fi

# Copy OVMF vars for UEFI boot
VARS="$BASE/OVMF_VARS_TEST.fd"
[ -f "$VARS" ] || cp /usr/share/edk2/ovmf/OVMF_VARS.fd "$VARS"

export GDK_BACKEND=x11
exec qemu-system-x86_64 \
    -name cutefish-os-test \
    -enable-kvm \
    -m 4096 \
    -smp 4 \
    -machine q35 \
    -cpu host \
    -global ICH9-LPC.disable_s3=1 \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/ovmf/OVMF_CODE.fd \
    -drive if=pflash,format=raw,file="$VARS" \
    -cdrom "$ISO" \
    -drive file="$TESTDISK",if=virtio,cache=none \
    -boot d \
    -netdev user,id=n0,hostfwd=tcp::2223-:22 \
    -device virtio-net-pci,netdev=n0 \
    -usb -device usb-tablet \
    -vga virtio -display gtk \
    -serial stdio
