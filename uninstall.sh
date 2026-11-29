#!/usr/bin/env bash
# Linux/uninstall.sh
set -e

DATA_DIR="$HOME/.local/share/flarial-auto"
APP_FILE="$HOME/.local/share/applications/flarial-auto-launcher.desktop"

pkill -f "flarial-auto.sh" 2>/dev/null || true

rm -f "$APP_FILE"
if command -v xdg-user-dir &>/dev/null; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
    rm -f "$DESKTOP_DIR/flarial-auto-launcher.desktop"
fi

rm -rf "$DATA_DIR"
rm -f /tmp/flarial-auto-launcher.lock

echo "Flarial Auto-Launcher (Linux) uninstalled successfully."
