#!/bin/bash
set -uo pipefail
HELPER=/usr/local/lib/cutefish-extras/run-install.sh
KEYS="browser-chromium browser-firefox browser-chrome browser-brave browser-opera browser-edge browser-safari ai-chatgpt ai-claude-desktop ai-claude-cli ai-grok ai-opencode ai-codex-cli ai-codex-gui ai-agy ai-antigravity tools-1password"
mkdir -p /tmp/apptests
for key in $KEYS; do
    echo "===== START $key $(date +%H:%M:%S) ====="
    timeout 900 "$HELPER" "$key" > "/tmp/apptests/$key.log" 2>&1
    rc=$?
    echo "RESULT $key rc=$rc $(date +%H:%M:%S)"
    tail -n 6 "/tmp/apptests/$key.log" | sed 's/^/  | /'
    echo "===== END $key ====="
done
echo ALL_DONE
