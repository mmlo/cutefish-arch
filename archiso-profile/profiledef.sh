#!/usr/bin/env bash
# CuteFish OS — archiso profile definition
# Generates a hybrid (BIOS + UEFI) live ISO image.

iso_name="cutefish-os"
iso_label="CUTEFISH_OS_$(date +%Y%m)"
iso_publisher="CuteFish OS <https://cutefishos.com>"
iso_application="CuteFish OS Live Environment"
iso_version="$(date +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=(
    'bios.syslinux.mbr'
    'bios.syslinux.eltorito'
    'uefi-ia32.grub.esp'
    'uefi-x64.grub.esp'
    'uefi-ia32.grub.eltorito'
    'uefi-x64.grub.eltorito'
)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')

# File permissions for the live filesystem
# Format: file_path permission_octal owner:group
file_permissions=(
    ["/etc/shadow"]="0:0:0400"
    ["/etc/gshadow"]="0:0:0400"
    ["/etc/sudoers.d/cutefish-live"]="0:0:0440"
    ["/usr/local/lib/cutefish-extras/run-install.sh"]="0:0:0755"
    ["/usr/local/lib/cutefish-extras/pacman-wrapper.sh"]="0:0:0755"
    ["/usr/local/bin/cutefish-install-launcher"]="0:0:0755"
)
