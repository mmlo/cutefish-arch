#!/bin/bash
set -euo pipefail
cd /home/mmlo/Downloads/cutefish/vm-arch
echo "SHA256 esperado:"
grep 'archlinux-2026.11.01-x86_64.iso$' sha256sums.txt | cut -d' ' -f1
echo "SHA256 calculado:"
sha256sum archlinux-2026.11.01-x86_64.iso | cut -d' ' -f1
sha256sum -c sha256sums.txt --ignore-missing
