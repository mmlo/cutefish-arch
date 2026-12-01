#!/bin/bash
# Instala as fontes EXATAS do ISO oficial (Inter OTF estática + Noto Mono)
# e corrige o fallback de monospace gerado pelo Cutefish.
set -euo pipefail
PW=archuser

echo "===== Removendo Inter variável do Arch ====="
echo "$PW" | sudo -S pacman -Rns --noconfirm inter-font || true

echo "===== Instalando fontes do ISO oficial ====="
echo "$PW" | sudo -S install -d /usr/local/share/fonts/cutefish-official
echo "$PW" | sudo -S cp -a /tmp/official-fonts/opentype/inter \
    /usr/local/share/fonts/cutefish-official/
echo "$PW" | sudo -S cp -a /tmp/official-fonts/truetype/noto/NotoMono-Regular.ttf \
    /usr/local/share/fonts/cutefish-official/

fc-cache -f

echo "===== Corrigindo fontconfig do usuário ====="
python3 - <<'PY'
p = '/home/archuser/.config/fontconfig/conf.d/99-cutefish.conf'
s = open(p).read()
s = s.replace('DejaVu Sans Mono', 'Noto Mono')
open(p, 'w').write(s)
PY

echo "===== Verificação ====="
for f in sans-serif monospace Inter "Noto Mono"; do
    printf "%-12s -> " "$f"; fc-match "$f"
done
echo FONTS_OFFICIAL_OK
