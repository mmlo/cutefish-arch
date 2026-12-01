#!/bin/bash
# Patch de compatibilidade com Qt 6.12 (handleThemeChange sem argumento) e
# conclusão dos componentes opcionais.
set -uo pipefail
PW=archuser
export PATH="/usr/lib/qt6/bin:$PATH"
cd ~/cutefish

echo "===== Patch Qt 6.12 ====="
python3 - <<'PY'
p = 'qt-plugins/platformtheme/platformtheme.cpp'
s = open(p).read()
old = '''    connect(m_hints, &HintsSettings::cursorThemeChanged, this, [] {
        for (auto *window : qGuiApp->allWindows()) {
            QWindowSystemInterface::handleThemeChange(window);
        }
    });'''
new = '''    connect(m_hints, &HintsSettings::cursorThemeChanged, this, [] {
        QWindowSystemInterface::handleThemeChange();
    });'''
if old in s:
    open(p, 'w').write(s.replace(old, new))
    print('PATCH_APLICADO')
elif 'handleThemeChange();' in s and 'allWindows()' not in s:
    print('PATCH_JA_APLICADO')
else:
    raise SystemExit('PATCH_NAO_ENCONTRADO')
PY

build_repo() {
    local repo="$1"
    [ -d "$repo" ] || { echo "SEM REPO: $repo"; return 0; }
    echo "===== CONFIG $repo $(date +%H:%M:%S) ====="
    cmake -S "$repo" -B "build/$repo" \
        -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF || return 1
    echo "===== BUILD $repo $(date +%H:%M:%S) ====="
    cmake --build "build/$repo" --parallel 2 || return 1
    echo "===== INSTALL $repo $(date +%H:%M:%S) ====="
    echo "$PW" | sudo -S cmake --install "build/$repo" || return 1
}

for repo in qt-plugins video-player calendar cutefish-dm; do
    build_repo "$repo" || { echo "FALHOU: $repo"; exit 1; }
done
build_repo debinstaller || echo "FALHOU: debinstaller (opcional Debian)"

echo "EXTRA_BUILD_FIX_OK $(date +%H:%M:%S)"
