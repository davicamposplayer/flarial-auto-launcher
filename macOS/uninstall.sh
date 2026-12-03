#!/usr/bin/env bash
# macOS/macOS_uninstall.sh
set -e

DATA_DIR="$HOME/Library/Application Support/flarial-auto"
APP_BUNDLE="$HOME/Applications/Flarial Auto-Launcher.app"

pkill -f "macOS_flarial-auto.sh" 2>/dev/null || true

rm -rf "$APP_BUNDLE"
rm -f "$HOME/Desktop/Flarial Auto-Launcher"
rm -rf "$DATA_DIR"
rmdir /tmp/flarial-auto-launcher.lockdir 2>/dev/null || true

echo "Flarial Auto-Launcher (macOS) uninstalled successfully."
