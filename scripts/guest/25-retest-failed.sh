#!/bin/bash
set -uo pipefail
HELPER=/usr/local/lib/cutefish-extras/run-install.sh
KEYS="browser-opera browser-edge ai-chatgpt ai-claude-desktop ai-claude-cli ai-opencode ai-antigravity browser-safari ai-grok ai-agy"
mkdir -p /tmp/apptests2
for key in $KEYS; do
    echo "===== START $key $(date +%H:%M:%S) ====="
    timeout 1200 "$HELPER" "$key" > "/tmp/apptests2/$key.log" 2>&1
    rc=$?
    echo "RESULT $key rc=$rc $(date +%H:%M:%S)"
    tail -n 8 "/tmp/apptests2/$key.log" | sed 's/^/  | /'
    echo "===== END $key ====="
done
echo RETEST_DONE
