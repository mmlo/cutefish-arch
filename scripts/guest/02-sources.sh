#!/bin/bash
# Clona os repositórios e busca as revisões pinadas de Skia e PDFium.
set -euo pipefail
cd ~
mkdir -p cutefish
cd cutefish

for repo in cutefish-toolkit cutefish-framework cutefish-core cutefish-compositor \
    filemanager icons wallpapers settings terminal xdg-desktop-portal-cutefish \
    system-monitor text-editor calculator clock disk-utility preview; do
    if [ ! -d "$repo/.git" ]; then
        echo "Clonando $repo ..."
        git clone --quiet "https://github.com/cutefishos/$repo.git"
    fi
done

echo "Módulo xcursor: $(pkg-config --modversion xcursor 2>/dev/null || echo FALTANDO)"

echo "Buscando Skia..."
cutefish-toolkit/scripts/fetch-skia.sh

echo "Buscando PDFium..."
cutefish-framework/scripts/fetch-pdfium.sh

echo "SOURCES_OK"
du -sh ~/cutefish/*
