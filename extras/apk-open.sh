#!/bin/bash
# Cutefish OS — Double-click .apk installer handler (active only when Waydroid is installed)
set -euo pipefail

if [ "${1:-}" = "--run" ]; then
    shift
    APK="${1:-}"
    PT=0
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in pt*) PT=1 ;; esac

    echo "╔══════════════════════════════════════════════════════════╗"
    if [ "$PT" = "1" ]; then
        echo "║       Cutefish OS — Instalador de App Android (.apk)     ║"
    else
        echo "║       Cutefish OS — Android App Installer (.apk)         ║"
    fi
    echo "╚══════════════════════════════════════════════════════════╝"
    echo ""
    if [ -z "$APK" ] || [ ! -f "$APK" ]; then
        echo "ERROR: APK file not found: $APK"
    else
        echo "📦 $(basename "$APK")"
        echo ""
        if /usr/local/lib/cutefish-extras/waydroid-helper.sh install-local "$APK"; then
            echo ""
            if [ "$PT" = "1" ]; then
                echo "✅ Aplicativo instalado! Ele já aparece no menu do sistema e em Central de Aplicativos → Instalados."
            else
                echo "✅ App installed! It is now in the system menu and in App Center → Installed."
            fi
        else
            echo ""
            if [ "$PT" = "1" ]; then
                echo "❌ Falha ao instalar o aplicativo Android."
            else
                echo "❌ Failed to install Android app."
            fi
        fi
    fi
    echo ""
    if [ "$PT" = "1" ]; then
        read -r -p "Pressione Enter para fechar..." _
    else
        read -r -p "Press Enter to close..." _
    fi
    exit 0
fi

APK="${1:-}"
[ -n "$APK" ] || exit 1
exec /usr/bin/cutefish-terminal -e /usr/local/lib/cutefish-extras/apk-open.sh --run "$APK"
