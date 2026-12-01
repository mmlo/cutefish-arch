#!/bin/bash
# Habilita autologin do SDDM na sessão Cutefish e reinicia a VM.
set -euo pipefail
PW=archuser

echo "PAM sddm-autologin: $(ls /etc/pam.d/sddm-autologin 2>/dev/null || echo AUSENTE)"
echo "$PW" | sudo -S install -d /etc/sddm.conf.d
echo "$PW" | sudo -S tee /etc/sddm.conf.d/autologin.conf > /dev/null <<'EOF'
[Autologin]
User=archuser
Session=cutefish-wayland.desktop
EOF
cat /etc/sddm.conf.d/autologin.conf
echo "Reiniciando..."
echo "$PW" | sudo -S reboot || true
