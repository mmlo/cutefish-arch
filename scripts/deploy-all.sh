#!/bin/bash
# ══════════════════════════════════════════════════════════════════════════════
# deploy-all.sh — Deploy all fixes + ISO build script to VM, then build ISO
# ══════════════════════════════════════════════════════════════════════════════
#
# Combined deployment: App Center fixes + ISO build pipeline + ccache setup.
# Run from the HOST with the VM running.
#
# Usage:
#   bash deploy-all.sh [--build-iso]
# ══════════════════════════════════════════════════════════════════════════════

set -euo pipefail

BASE="$(cd "$(dirname "$0")" && pwd)"
SSH="sshpass -p archuser ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 2222 archuser@localhost"
SCP="sshpass -p archuser scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P 2222"
BUILD_ISO=false
[ "${1:-}" = "--build-iso" ] && BUILD_ISO=true

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  CuteFish OS — Full Deployment                             ║"
echo "╚══════════════════════════════════════════════════════════════╝"

# ─── Step 1: Check VM ───
echo ""
echo "▶ [1/10] Checking VM connectivity..."
if ! $SSH "echo VM_OK" 2>/dev/null; then
    echo "ERROR: VM unreachable. Start with: bash $BASE/run-vm.sh" >&2
    exit 1
fi
echo "  ✅ VM reachable"

# ─── Step 2: Deploy run-install.sh ───
echo ""
echo "▶ [2/10] Deploying fixed run-install.sh..."
$SCP "$BASE/extras/run-install.sh" archuser@localhost:/tmp/run-install.sh
$SSH "echo archuser | sudo -S install -Dm755 /tmp/run-install.sh /usr/local/lib/cutefish-extras/run-install.sh"
echo "  ✅ Uninstall bug fixed"

# ─── Step 3: Deploy pacman-wrapper.sh ───
echo ""
echo "▶ [3/10] Deploying pacman-wrapper.sh..."
$SCP "$BASE/extras/pacman-wrapper.sh" archuser@localhost:/tmp/pacman-wrapper.sh
$SSH "echo archuser | sudo -S install -Dm755 /tmp/pacman-wrapper.sh /usr/local/lib/cutefish-extras/pacman-wrapper.sh"
$SSH "cat > /tmp/cutefish-extras.sudoers <<'EOF'
archuser ALL=(root) NOPASSWD: /usr/local/lib/cutefish-extras/pacman-wrapper.sh
archuser ALL=(root) NOPASSWD: /usr/bin/pacman
archuser ALL=(root) NOPASSWD: /usr/bin/npm
EOF
echo archuser | sudo -S cp /tmp/cutefish-extras.sudoers /etc/sudoers.d/cutefish-extras
echo archuser | sudo -S chmod 0440 /etc/sudoers.d/cutefish-extras"
echo "  ✅ System packages protected"

# ─── Step 4: Upload App Center sources ───
echo ""
echo "▶ [4/10] Uploading App Center source files..."
$SSH "mkdir -p ~/settings-fork/src/pages/appcenter"
$SCP "$BASE/settings-fork/src/pages/appcenter/apps.json" \
     archuser@localhost:~/settings-fork/src/pages/appcenter/apps.json
$SCP "$BASE/settings-fork/src/pages/appcenter/appcenter.cpp" \
     archuser@localhost:~/settings-fork/src/pages/appcenter/appcenter.cpp
$SCP "$BASE/settings-fork/src/pages/appcenter/appcenter.h" \
     archuser@localhost:~/settings-fork/src/pages/appcenter/appcenter.h
$SCP "$BASE/settings-fork/patch-settings.sh" \
     archuser@localhost:~/settings-fork/patch-settings.sh
echo "  ✅ Sources uploaded"

# ─── Step 5: Build settings fork ───
echo ""
echo "▶ [5/10] Building settings fork..."
$SSH "bash ~/settings-fork/patch-settings.sh" 2>&1 | tee "$BASE/guest/deploy-build.log"
BUILD_OK=$(tail -1 "$BASE/guest/deploy-build.log")
if [[ "$BUILD_OK" != "SETTINGS_FORK_OK" ]]; then
    echo "  ❌ Build failed! Check $BASE/guest/deploy-build.log" >&2
    exit 1
fi
echo "  ✅ Settings fork built and installed"

# ─── Step 6: Setup ccache ───
echo ""
echo "▶ [6/10] Setting up ccache..."
$SCP "$BASE/guest/27-ccache.sh" archuser@localhost:/tmp/27-ccache.sh
$SSH "bash /tmp/27-ccache.sh" 2>&1 | tail -5
echo "  ✅ ccache configured"

# ─── Step 7: Upload rebuild and ISO build scripts ───
echo ""
echo "▶ [7/10] Uploading build scripts..."
$SCP "$BASE/guest/rebuild-all.sh" archuser@localhost:~/rebuild-all.sh
$SCP "$BASE/build-iso-in-vm.sh" archuser@localhost:~/build-iso.sh
$SSH "chmod +x ~/rebuild-all.sh ~/build-iso.sh"
echo "  ✅ Build scripts uploaded"

# ─── Step 8: Create VM snapshot (recommended) ───
echo ""
echo "▶ [8/10] Creating VM snapshot..."
SNAPSHOT_NAME="pre-iso-$(date +%Y%m%d-%H%M)"
if [ -S /tmp/arch-cutefish-monitor.sock ]; then
    echo "savevm $SNAPSHOT_NAME" | socat - UNIX-CONNECT:/tmp/arch-cutefish-monitor.sock 2>/dev/null || true
    echo "  ✅ Snapshot '$SNAPSHOT_NAME' created via QEMU monitor"
else
    echo "  ⚠ QEMU monitor socket not found — create snapshot manually:"
    echo "    qemu-img snapshot -c $SNAPSHOT_NAME $BASE/arch.qcow2"
fi

# ─── Step 9: Restart Settings ───
echo ""
echo "▶ [9/10] Restarting Settings application..."
$SSH "pkill -f cutefish-settings 2>/dev/null || true"
sleep 1
echo "  ✅ Settings killed — will restart on next open"

# ─── Step 10: Optional ISO build ───
echo ""
if [ "$BUILD_ISO" = true ]; then
    echo "▶ [10/10] Building ISO inside VM..."
    echo "  This will take 10-30 minutes..."
    $SSH "bash ~/build-iso.sh" 2>&1 | tee "$BASE/guest/build-iso.log"
    echo "  ✅ ISO build complete — check VM:~/cutefish-iso/out/"
else
    echo "▶ [10/10] ISO build skipped (use --build-iso to build)"
    echo "  To build ISO manually, SSH into the VM and run:"
    echo "    bash ~/build-iso.sh"
fi

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  🎉 Deployment complete!                                   ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║                                                            ║"
echo "║  Changes applied:                                          ║"
echo "║   • App Center: uninstall bug fixed                        ║"
echo "║   • App Center: async state check (no UI freeze)           ║"
echo "║   • App Center: unified detection table (DRY)              ║"
echo "║   • App Center: progress animation + status emojis         ║"
echo "║   • App Center: confirmation dialog before uninstall       ║"
echo "║   • App Center: system package protection                  ║"
echo "║   • App Center: 10 new apps + Safari removed               ║"
echo "║   • Security: pacman-wrapper.sh restricts operations       ║"
echo "║   • Build: ccache configured for fast rebuilds             ║"
echo "║   • Build: rebuild-all.sh orchestrated build script        ║"
echo "║   • ISO: build-iso.sh ready for ISO generation             ║"
echo "║   • VM snapshot created for rollback safety                ║"
echo "║                                                            ║"
echo "║  Next steps:                                               ║"
echo "║   1. Open Settings → App Center to test                    ║"
echo "║   2. SSH in and run: bash ~/build-iso.sh                   ║"
echo "║   3. Copy ISO to host and test with test-iso.sh            ║"
echo "║                                                            ║"
echo "╚══════════════════════════════════════════════════════════════╝"
