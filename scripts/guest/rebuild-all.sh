#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# rebuild-all.sh — Full rebuild of all CuteFish components in correct order
# ══════════════════════════════════════════════════════════════════════════════
# Uses ccache if available. Supports --clean for fresh builds.
# Parallelism is auto-detected based on available CPU cores.
set -euo pipefail
PW=archuser
SRC="$HOME/cutefish"
BUILD="$HOME/cutefish/build"
JOBS=$(nproc)

# Use ccache if available
CMAKE_EXTRA=""
if command -v ccache &>/dev/null; then
    CMAKE_EXTRA="-DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache"
    echo "▶ ccache enabled ($(ccache -s | grep 'cache size' | head -1))"
fi

CLEAN=false
[ "${1:-}" = "--clean" ] && CLEAN=true

build() {
    local name="$1"
    local extra_flags="${2:-}"
    echo ""
    echo "════════════════════════════════════════════════"
    echo "  Building: $name"
    echo "════════════════════════════════════════════════"
    
    if [ "$CLEAN" = true ]; then
        rm -rf "$BUILD/$name"
    fi
    
    local start=$(date +%s)
    cmake -S "$SRC/$name" -B "$BUILD/$name" \
        -DCMAKE_INSTALL_PREFIX=/usr \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_TESTING=OFF \
        $CMAKE_EXTRA \
        $extra_flags 2>&1 | tail -3
    
    cmake --build "$BUILD/$name" --parallel "$JOBS" 2>&1 | tail -5
    echo "$PW" | sudo -S cmake --install "$BUILD/$name" 2>&1 | tail -3
    
    local elapsed=$(( $(date +%s) - start ))
    echo "  ✅ $name built in ${elapsed}s"
}

STARTED=$(date +%s)

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  CuteFish — Full Rebuild ($(date +%H:%M:%S))                        ║"
echo "║  Jobs: $JOBS cores, ccache: $(command -v ccache &>/dev/null && echo ON || echo OFF)                     ║"
echo "╚══════════════════════════════════════════════════════════════╝"

# Phase 1: Core (sequential — each depends on the previous)
build cutefish-toolkit
build cutefish-framework
build icons
build cutefish-core
build filemanager
build terminal
build xdg-desktop-portal-cutefish
build settings
build system-monitor
build text-editor
build calculator
build clock
build disk-utility
build preview
build cutefish-compositor
build wallpapers

# Phase 2: Extra components
build qt-plugins
build video-player
build cutefish-dm
build cutefish-installer

# Calendar needs special handling (libical3)
if pkg-config --exists 'libical >= 3.0'; then
    build calendar
else
    echo "  ⚠ Skipping calendar: libical3 not found"
fi

TOTAL=$(( $(date +%s) - STARTED ))
MINS=$((TOTAL / 60))
SECS=$((TOTAL % 60))

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  🎉 Full rebuild complete in ${MINS}m${SECS}s                       ║"
echo "╚══════════════════════════════════════════════════════════════╝"

if command -v ccache &>/dev/null; then
    echo ""
    echo "ccache stats:"
    ccache -s | head -8
fi
echo "REBUILD_OK"
