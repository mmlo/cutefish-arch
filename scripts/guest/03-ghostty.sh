#!/bin/bash
# Compila e instala o libghostty-vt estático para o terminal do Cutefish.
set -euo pipefail
PW=archuser
BASE=~/cutefish/ghostty-vt
mkdir -p "$BASE"
cd "$BASE"

zig=zig-$(uname -m)-linux-0.17.1
echo "Baixando Zig 0.17.1..."
curl -fsSLO "https://ziglang.org/download/0.17.1/$zig.tar.xz"
curl -fsSLO "https://ziglang.org/download/0.17.1/$zig.tar.xz.minisig"
minisign -Vm "$zig.tar.xz" -P RWSGOq2NVecA2UPNdBUZykf1CCb147pkmdtYxgb3Ti+JO/wCYvhbAb/U
tar -xJf "$zig.tar.xz"

base=https://release.files.ghostty.org/libghostty-vt/1.0.1
for f in libghostty-vt-1.0.1.tar.gz libghostty-vt-1.0.1-deps.tar.gz; do
    echo "Baixando $f ..."
    curl -fsSLO "$base/$f"
    curl -fsSLO "$base/$f.minisig"
    minisign -Vm "$f" -P RWQlAjJC23149WL2sEpT/l0QKy7hMIFhYdQOFy0Z7z7PbneUgvlsnYcV
    tar -xzf "$f"
done

echo "Compilando libghostty-vt..."
cd "$BASE/libghostty-vt-1.0.1"
DESTDIR="$BASE/stage" "../$zig/zig" build --prefix /usr \
    --prefix-lib-dir lib/cutefish-ghostty-vt \
    --prefix-include-dir include/cutefish-ghostty-vt \
    --system ../libghostty-vt-1.0.1-deps -Doptimize=ReleaseFast

echo "Instalando..."
cd "$BASE/stage/usr"
echo "$PW" | sudo -S install -Dm644 -t /usr/lib/cutefish-ghostty-vt \
    lib/cutefish-ghostty-vt/libghostty-vt.a
echo "$PW" | sudo -S cp -r include/cutefish-ghostty-vt /usr/include/
echo "$PW" | sudo -S install -d /usr/share/pkgconfig
echo "$PW" | sudo -S tee /usr/share/pkgconfig/cutefish-ghostty-vt.pc > /dev/null << 'EOF'
libdir=/usr/lib/cutefish-ghostty-vt
includedir=/usr/include/cutefish-ghostty-vt

Name: cutefish-ghostty-vt
Description: libghostty-vt, static, for building Cutefish
Version: 1.0.1
Cflags: -I${includedir} -DGHOSTTY_STATIC
Libs: -L${libdir} -lghostty-vt -lm
EOF
pkg-config --modversion cutefish-ghostty-vt
echo GHOSTTY_OK
