#!/bin/bash
# Aplica o fork: atualiza settings, injeta página App Center + traduções PT-BR e builda.
set -euo pipefail
PW=archuser
SRC=/home/archuser/settings-fork

cd ~/cutefish
if [ -d settings/.git ]; then
    cd settings
    git checkout -- .
    rm -rf src/pages/appcenter
else
    rm -rf settings
    git clone --quiet https://github.com/cutefishos/settings.git
    cd settings
fi

mkdir -p src/pages/appcenter
cp "$SRC/src/pages/appcenter/apps.json"      src/pages/appcenter/
cp "$SRC/src/pages/appcenter/appcenter.cpp"  src/pages/appcenter/
cp "$SRC/src/pages/appcenter/appcenter.h"    src/pages/appcenter/
cp "$SRC/src/pages/appcenter/packages.h"     src/pages/appcenter/
cp "$SRC/src/pages/appcenter/packages.cpp"   src/pages/appcenter/

python3 - <<'PY'
import re
from pathlib import Path

p = Path('src/window/pagelist.cpp')
s = p.read_text()
old = '''    add({.id = "general", .name = "general", .title = trNoop("General"), .icon = "general.svg",
         .iconColor = Color::rgb(0x999999), .group = 2});'''
new = '''    add({.id = "appcenter", .name = "appcenter", .title = trNoop("App Center"), .icon = "softwareupdate.svg",
         .iconColor = Color::rgb(0x2EC347), .group = 2,
         .keywords = trNoop("install, uninstall, apps, software, browsers, AI, applications")});
    add({.id = "general", .name = "general", .title = trNoop("General"), .icon = "general.svg",
         .iconColor = Color::rgb(0x999999), .group = 2});'''
assert old in s, "pagelist.cpp anchor not found"
p.write_text(s.replace(old, new))

p = Path('CMakeLists.txt')
s = p.read_text()
old = 'install(DIRECTORY src/images/ DESTINATION ${SETTINGS_DATA_DIR}/images)'
new = '''install(DIRECTORY src/images/ DESTINATION ${SETTINGS_DATA_DIR}/images)
install(DIRECTORY src/pages/appcenter/ DESTINATION ${SETTINGS_DATA_DIR}/appcenter
        FILES_MATCHING PATTERN "*.json")'''
assert old in s, "CMakeLists.txt anchor not found"
p.write_text(s.replace(old, new))

# Expose custom compositor shortcuts in Settings -> Shortcuts so users can edit them
p = Path('src/pages/shortcuts/shortcutsmodel.cpp')
s = p.read_text()
old_sc = '        {"toggle-clipboard-history", kGeneral, trNoop("Show the clipboard history")},'
new_sc = '''        {"toggle-clipboard-history", kGeneral, trNoop("Show the clipboard history")},
        {"open-default-browser", kGeneral, trNoop("Open default browser")},
        {"open-file-manager", kGeneral, trNoop("Open file manager")},
        {"open-one-password", kGeneral, trNoop("Open 1Password")},
        {"open-terminal", kGeneral, trNoop("Open terminal")},'''
assert old_sc in s, "shortcutsmodel.cpp anchor not found"
p.write_text(s.replace(old_sc, new_sc, 1))

# Inject PT-BR translations for App Center + custom Shortcuts UI strings into po/pt_BR.po
po_path = Path('po/pt_BR.po')
po_text = po_path.read_text()
existing_ids = set(re.findall(r'^msgid "(.*)"$', po_text, re.M))

translations = [
    ("Open default browser", "Abrir navegador padrão"),
    ("Open file manager", "Abrir gerenciador de arquivos"),
    ("Open 1Password", "Abrir 1Password"),
    ("Open terminal", "Abrir terminal"),
    ("App Center", "Central de Aplicativos"),
    ("install, uninstall, apps, software, browsers, AI, applications",
     "instalar, desinstalar, aplicativos, apps, software, navegadores, IA"),
    ("Apps", "Aplicativos"),
    ("Updates", "Atualizações"),
    ("Update", "Atualizar"),
    ("Update available", "Atualização disponível"),
    ("Check now", "Verificar"),
    ("Update all", "Atualizar tudo"),
    ("Checking for updates…", "Verificando atualizações…"),
    ("Everything is up to date", "Tudo está atualizado"),
    ("updates available", "atualizações disponíveis"),
    ("updates available — open the Updates tab to install",
     "atualizações disponíveis — abra a aba Atualizações para instalar"),
    ("System Update", "Atualização do sistema"),
    ("Installed", "Instalados"),
    ("All", "Todos"),
    ("Packages", "Pacotes"),
    ("Pacman", "Pacman"),
    ("AUR", "AUR"),
    ("Install", "Instalar"),
    ("Locked", "Bloqueado"),
    ("Uninstall", "Desinstalar"),
    ("System", "Sistema"),
    ("Cancel", "Cancelar"),
    ("Close", "Fechar"),
    ("Search packages", "Pesquisar pacotes"),
    ("Type at least two characters to search.", "Digite pelo menos dois caracteres para pesquisar."),
    ("The query failed.", "A consulta falhou."),
    ("packages", "pacotes"),
    ("Running…", "Executando…"),
    ("Working…", "Processando…"),
    ("Failed to start the command", "Falha ao iniciar o comando"),
    ("Could not start the command.", "Não foi possível iniciar o comando."),
    ("Finished successfully", "Concluído com sucesso"),
    ("Done", "Concluído"),
    ("Failed or cancelled", "Falhou ou foi cancelado"),
    ("Process exited with errors", "Processo encerrado com erros"),
    ("Cancelling…", "Cancelando…"),
    ("Confirm Uninstall", "Confirmar desinstalação"),
    ("Are you sure you want to uninstall", "Tem certeza de que deseja desinstalar"),
    ("Install the required runtime above before installing apps in this category.",
     "Instale o componente necessário acima antes de instalar apps desta categoria."),
]

added = []
for msgid, msgstr in translations:
    if msgid not in existing_ids:
        added.append(f'\n#: src/pages/appcenter/appcenter.cpp\nmsgid "{msgid}"\nmsgstr "{msgstr}"\n')

if added:
    po_path.write_text(po_text.rstrip() + "\n" + "".join(added))
print(f'PATCH_OK (pt_BR +{len(added)} strings)')
PY

cd ~/cutefish
if [ "${CLEAN_BUILD:-0}" = "1" ] || [ ! -f build/settings/CMakeCache.txt ]; then
    rm -rf build/settings
fi
cmake -S settings -B build/settings \
    -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
cmake --build build/settings --parallel 2
echo "$PW" | sudo -S cmake --install build/settings

# ── Sudoers: App Center pode instalar/remover pacotes sem senha de TTY ──
# Usa %wheel para funcionar tanto com archuser quanto com usuários criados pelo instalador.
echo "$PW" | sudo -S bash -c 'cat > /etc/sudoers.d/cutefish-appcenter << "EOF"
# CuteFish App Center — operações de pacote sem TTY para membros de %wheel
%wheel ALL=(root) NOPASSWD: /usr/local/lib/cutefish-extras/pacman-wrapper.sh
%wheel ALL=(root) NOPASSWD: /usr/bin/pacman
%wheel ALL=(root) NOPASSWD: /usr/bin/npm
%wheel ALL=(root) NOPASSWD: /usr/bin/bash /tmp/install-codex-arch.sh
%wheel ALL=(root) NOPASSWD: /usr/bin/cp
%wheel ALL=(root) NOPASSWD: /usr/bin/rm
%wheel ALL=(root) NOPASSWD: /usr/bin/mkdir
%wheel ALL=(root) NOPASSWD: /usr/bin/tar
%wheel ALL=(root) NOPASSWD: /usr/bin/ln
%wheel ALL=(root) NOPASSWD: /usr/bin/update-desktop-database
EOF
chmod 440 /etc/sudoers.d/cutefish-appcenter
visudo -c -f /etc/sudoers.d/cutefish-appcenter'
echo "SUDOERS_OK"

# ── Baixa ícones em /tmp e instala com sudo (sem Permission denied) ──
echo "$PW" | sudo -S install -d -m 755 /usr/share/cutefish-settings/appcenter/icons
mkdir -p /tmp/appcenter-icons
python3 - <<'PY'
import json, os, urllib.request

data = json.load(open('/home/archuser/cutefish/settings/src/pages/appcenter/apps.json'))
dest_dir = '/usr/share/cutefish-settings/appcenter/icons'
tmp_dir = '/tmp/appcenter-icons'
force_refresh = {'vlc.png', 'obs.png', 'vivaldi.png'}

for cat in data['categories']:
    for app in cat['apps']:
        url = app['icon']
        name = url.rsplit('/', 1)[-1]
        dest = os.path.join(dest_dir, name)
        if os.path.exists(dest) and os.path.getsize(dest) > 0 and name not in force_refresh:
            continue
        tmp_path = os.path.join(tmp_dir, name)
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'CutefishAppCenter/1.0'})
            with urllib.request.urlopen(req, timeout=15) as r:
                content = r.read()
            if len(content) > 0:
                with open(tmp_path, 'wb') as f:
                    f.write(content)
                print('OK', name, len(content))
        except Exception as e:
            print('FALTA', name, e)
PY
if compgen -G "/tmp/appcenter-icons/*" > /dev/null; then
    echo "$PW" | sudo -S install -m 644 /tmp/appcenter-icons/* /usr/share/cutefish-settings/appcenter/icons/
    rm -rf /tmp/appcenter-icons
fi
echo SETTINGS_FORK_OK
