#!/bin/bash
# Base: git/gh, zsh + Oh My Zsh, Brave (padrão) e 1Password.
set -euo pipefail
PW=archuser

echo "===== git, gh, zsh e plugins ====="
echo "$PW" | sudo -S pacman -S --needed --noconfirm git github-cli zsh \
    zsh-syntax-highlighting zsh-autosuggestions

if [ ! -d ~/.oh-my-zsh/.git ]; then
    git clone --quiet https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh
fi
cp -n ~/.oh-my-zsh/templates/zshrc.zsh-template ~/.zshrc
python3 - <<'PY'
p = '/home/archuser/.zshrc'
s = open(p).read()
s = s.replace('plugins=(git)', 'plugins=(git zsh-syntax-highlighting zsh-autosuggestions)')
open(p, 'w').write(s)
PY
sudo -u archuser chsh -s /bin/zsh archuser 2>/dev/null || echo "$PW" | sudo -S chsh -s /bin/zsh archuser

echo "===== Brave + 1Password (AUR, fontes oficiais dos fornecedores) ====="
mkdir -p ~/aur
cd ~/aur
for pkg in brave-bin 1password; do
    [ -d "$pkg/.git" ] || git clone --quiet "https://aur.archlinux.org/$pkg.git"
    (cd "$pkg" && makepkg -f --noconfirm && echo "$PW" | sudo -S pacman -U --noconfirm ./*.pkg.tar.zst)
done

echo "===== Verificação ====="
getent passwd archuser | cut -d: -f7
grep '^plugins=' ~/.zshrc
command -v gh brave 1password 2>/dev/null || true
echo BASE_OK
