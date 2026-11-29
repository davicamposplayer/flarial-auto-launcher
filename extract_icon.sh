#!/usr/bin/env bash
# Linux/extract_icon.sh
set -e

DATA_DIR="$HOME/.local/share/flarial-auto"
mkdir -p "$DATA_DIR"

FP_ICON=$(find "$HOME/.local/share/flatpak/app/io.mrarm.mcpelauncher" "/var/lib/flatpak/app/io.mrarm.mcpelauncher" -name "*.png" 2>/dev/null | grep -E "128x128|256x256|icon" | head -n 1 || true)

if [[ -z "$FP_ICON" ]]; then
    echo "Error: No icon found inside io.mrarm.mcpelauncher Flatpak."
    exit 1
fi

cp "$FP_ICON" "$DATA_DIR/flarial.png"
echo "Icon extracted successfully to: $DATA_DIR/flarial.png"
