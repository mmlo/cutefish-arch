#!/bin/bash
# Alinha o boot (GRUB + Plymouth) e o Display Manager (cutefish-dm) ao padrão
# oficial do CutefishOS, adaptado para Arch Linux.
set -euo pipefail
PW=archuser
echo "$PW" | sudo -S -v

echo "===== 1. Instalando Plymouth e tema oficial cutefish-logo ====="
sudo pacman -S --needed --noconfirm plymouth

sudo install -d /usr/share/plymouth/themes
sudo rm -rf /usr/share/plymouth/themes/cutefish-logo /usr/share/plymouth/themes/cutefish-text
sudo cp -a ~/cutefish/plymouth-theme/cutefish-logo /usr/share/plymouth/themes/
sudo cp -a ~/cutefish/plymouth-theme/cutefish-text /usr/share/plymouth/themes/

# Adiciona o selo discreto "Arch Linux Edition" na base inferior do splash oficial
if [ -f /tmp/arch-badge.png ]; then
    sudo install -m 644 /tmp/arch-badge.png /usr/share/plymouth/themes/cutefish-logo/arch-badge.png
    sudo python3 - <<'PY'
from pathlib import Path
p = Path('/usr/share/plymouth/themes/cutefish-logo/cutefish-logo.script')
s = p.read_text()
marker = 'logo.sprite.SetZ (10000);'
badge_code = '''logo.sprite.SetZ (10000);

arch_badge.image = Image("arch-badge.png");
arch_badge.sprite = Sprite(arch_badge.image);
arch_badge.sprite.SetX (Window.GetWidth()  / 2 - arch_badge.image.GetWidth() / 2);
arch_badge.sprite.SetY (Window.GetHeight() - arch_badge.image.GetHeight() - 48);
arch_badge.sprite.SetOpacity (1);
arch_badge.sprite.SetZ (10000);'''
if 'arch-badge.png' not in s and marker in s:
    p.write_text(s.replace(marker, badge_code, 1))
    print('Plymouth: arch-badge.png posicionado na base inferior')
PY
fi

# Adiciona hook plymouth na linha ativa HOOKS=(...) do /etc/mkinitcpio.conf
sudo python3 - <<'PY'
import re
from pathlib import Path
p = Path('/etc/mkinitcpio.conf')
s = p.read_text()
def add_plymouth(m):
    line = m.group(0)
    if 'plymouth' in line:
        return line
    if 'sd-vconsole' in line:
        return line.replace('sd-vconsole', 'sd-vconsole plymouth', 1)
    if 'kms' in line:
        return line.replace('kms', 'kms plymouth', 1)
    return line
new_s = re.sub(r'^HOOKS=\(.*\)$', add_plymouth, s, flags=re.M)
if new_s != s:
    p.write_text(new_s)
    print('mkinitcpio.conf: hook plymouth adicionado na linha HOOKS')
else:
    print('mkinitcpio.conf: hook plymouth já presente na linha HOOKS')
PY

sudo plymouth-set-default-theme -R cutefish-logo

echo "===== 2. Instalando tema oficial do GRUB do Cutefish ====="
sudo rm -rf /usr/share/grub/themes/cutefish
sudo install -d /usr/share/grub/themes/cutefish
sudo cp -a ~/cutefish/plymouth-theme/grub/cutefish/* /usr/share/grub/themes/cutefish/

sudo tee /etc/default/grub >/dev/null <<'EOF'
# Cutefish OS (Arch Linux) — GRUB no padrão oficial do Cutefish
GRUB_DEFAULT=0
GRUB_TIMEOUT=1
GRUB_TIMEOUT_STYLE=hidden
GRUB_DISTRIBUTOR="Cutefish"

# Mesma resolução/comportamento da ISO oficial (legível em qualquer tela/VM)
GRUB_GFXMODE=800x600
GRUB_GFXPAYLOAD_LINUX=keep

# Tema oficial do repositório cutefishos/plymouth-theme
GRUB_THEME="/usr/share/grub/themes/cutefish/theme.txt"

# Splash contínuo: GRUB -> Plymouth (cutefish-logo) -> cutefish-dm
GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 splash plymouth.force-scale=1 rd.udev.log_level=3"
GRUB_CMDLINE_LINUX=""

GRUB_DISABLE_SUBMENU=y
GRUB_DISABLE_RECOVERY=true
GRUB_DISABLE_OS_PROBER=false
EOF

sudo grub-mkconfig -o /boot/grub/grub.cfg

echo "===== 3. Configurando cutefish-dm (padrão oficial, PAM Arch) ====="
if ! id cutefish-greeter >/dev/null 2>&1; then
    sudo useradd --system --user-group --create-home \
        --home-dir /var/lib/cutefish-greeter --shell /usr/bin/nologin \
        --comment "Cutefish login screen" cutefish-greeter
fi
sudo install -d -o cutefish-greeter -g cutefish-greeter /var/lib/cutefish-greeter
sudo install -d -m 755 /var/lib/cutefish-dm

# sysusers.d para a ISO criar o usuário automaticamente via systemd-sysusers
sudo install -d /usr/lib/sysusers.d
sudo tee /usr/lib/sysusers.d/cutefish-dm.conf >/dev/null <<'EOF'
u cutefish-greeter - "Cutefish login screen" /var/lib/cutefish-greeter /usr/bin/nologin
EOF

# PAM do cutefish-dm adaptado para Arch Linux
sudo tee /etc/pam.d/cutefish-dm >/dev/null <<'EOF'
#%PAM-1.0

auth        requisite   pam_nologin.so
auth        required    pam_succeed_if.so user != root quiet_success
auth        include     system-login
-auth       optional    pam_gnome_keyring.so

account     include     system-login

password    include     system-login

session     include     system-login
-session    optional    pam_gnome_keyring.so auto_start
session     required    pam_env.so envfile=/etc/locale.conf user_readenv=1
EOF

sudo tee /etc/pam.d/cutefish-dm-greeter >/dev/null <<'EOF'
#%PAM-1.0

auth        required    pam_permit.so

account     include     system-auth

session     optional    pam_keyinit.so force revoke
session     required    pam_limits.so
session     optional    pam_loginuid.so
session     include     system-auth
-session    optional    pam_systemd.so
session     required    pam_env.so envfile=/etc/locale.conf

password    required    pam_deny.so
EOF

# Ajusta EnvironmentFile do cutefish-dm.service para /etc/locale.conf (Arch)
sudo sed -i 's|/etc/default/locale|/etc/locale.conf|g' /usr/lib/systemd/system/cutefish-dm.service
sudo systemctl daemon-reload

# Remove autologin do SDDM e troca para cutefish-dm
sudo systemctl disable sddm.service 2>/dev/null || true
sudo systemctl enable cutefish-dm.service

# Política oficial do Firefox (menu global no Cutefish)
sudo install -d /etc/firefox/policies
sudo cp ~/cutefish/packaging/debian/cutefish-desktop/debian/firefox/policies.json \
    /etc/firefox/policies/policies.json 2>/dev/null || true

echo "===== Verificação ====="
plymouth-set-default-theme
systemctl is-enabled cutefish-dm.service
id cutefish-greeter
echo "OFFICIAL_BOOT_AND_DM_OK"
