#!/bin/bash
# Compila o servidor MCP cutefish-computer-use (recurso de controle por agente).
set -euo pipefail
PW=archuser
cd ~/cutefish/cutefish-computer-use

# No Arch não existe o registry de crates do Debian; deixa o Cargo buscar na crates.io.
rm -f .cargo/config.toml
rmdir .cargo 2>/dev/null || true

cargo build --release
echo "$PW" | sudo -S install target/release/cutefish-computer-use /usr/bin/
echo "=== VERIFICACAO ==="
command -v cutefish-computer-use
cutefish-computer-use --version 2>&1 | head -n 3 || true
echo COMPUTER_USE_OK
