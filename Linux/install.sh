#!/usr/bin/env bash
# Linux/install.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE}")" && pwd)"
DATA_DIR="$HOME/.local/share/flarial-auto"
APP_DIR="$HOME/.local/share/applications"

mkdir -p "$DATA_DIR" "$APP_DIR"

if [[ ! -f "$SCRIPT_DIR/flarial-auto.sh" ]]; then
    echo "Error: flarial-auto.sh not found in $SCRIPT_DIR"
    exit 1
fi

cp "$SCRIPT_DIR/flarial-auto.sh" "$DATA_DIR/flarial-auto.sh"
chmod +x "$DATA_DIR/flarial-auto.sh"

ICON_PATH="utilities-terminal"
if [[ ! -f "$DATA_DIR/flarial.png" && -f "$SCRIPT_DIR/extract_icon.sh" ]]; then
    bash "$SCRIPT_DIR/extract_icon.sh" 2>/dev/null || true
fi
if [[ -f "$DATA_DIR/flarial.png" ]]; then
    ICON_PATH="$DATA_DIR/flarial.png"
fi

DESKTOP_FILE="$APP_DIR/flarial-auto-launcher.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=Flarial Auto-Launcher
Comment=Launch Flarial Client with performance presets & telemetry HUD
Exec=/usr/bin/env bash "$DATA_DIR/flarial-auto.sh"
Icon=$ICON_PATH
Terminal=false
Categories=Game;
EOF

chmod +x "$DESKTOP_FILE"

if command -v xdg-user-dir &>/dev/null; then
    DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
    if [[ -d "$DESKTOP_DIR" ]]; then
        cp "$DESKTOP_FILE" "$DESKTOP_DIR/flarial-auto-launcher.desktop"
        chmod +x "$DESKTOP_DIR/flarial-auto-launcher.desktop"
    fi
fi

echo "Installed successfully to $DATA_DIR"
echo "Application shortcut created at $DESKTOP_FILE"
