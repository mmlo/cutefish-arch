#!/bin/bash
# Cutefish OS — Double-click .exe/.msi runner/installer handler (active only when Wine is installed)
set -euo pipefail

FILE="${1:-}"
[ -n "$FILE" ] && [ -f "$FILE" ] || exit 1
exec /usr/local/lib/cutefish-extras/wine-helper.sh run-local "$FILE" >/tmp/cutefish-wine-open.log 2>&1
