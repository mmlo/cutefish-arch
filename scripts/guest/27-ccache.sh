#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# setup-ccache.sh — Install and configure ccache for faster CuteFish rebuilds
# ══════════════════════════════════════════════════════════════════════════════
# Reduces a full rebuild from ~45min to ~5min on second build.
# Run once inside the VM.
set -euo pipefail
PW=archuser

echo "▶ Installing ccache..."
echo "$PW" | sudo -S pacman -S --needed --noconfirm ccache

echo "▶ Configuring ccache..."
# 10GB cache: enough for Skia + all CuteFish components
ccache --max-size=10G
ccache --set-config=compiler_check=mtime

# Make CMake use ccache by default
mkdir -p ~/.config/cmake
cat > ~/.config/cmake/presets.json <<'EOF'
{
  "version": 3,
  "configurePresets": [
    {
      "name": "default",
      "cacheVariables": {
        "CMAKE_C_COMPILER_LAUNCHER": "ccache",
        "CMAKE_CXX_COMPILER_LAUNCHER": "ccache"
      }
    }
  ]
}
EOF

# Also set environment for non-CMake builds
cat >> ~/.zshrc <<'ZSH'

# ccache for faster builds
export PATH="/usr/lib/ccache/bin:$PATH"
ZSH

echo "▶ Current ccache stats:"
ccache -s
echo "CCACHE_OK"
