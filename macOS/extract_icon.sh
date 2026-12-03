#!/usr/bin/env bash
# macOS/macOS_extract_icon.sh
set -e

DATA_DIR="$HOME/Library/Application Support/flarial-auto"
mkdir -p "$DATA_DIR"

APP_PATH=""
for candidate in "/Applications/Minecraft Bedrock Launcher.app" "$HOME/Applications/Minecraft Bedrock Launcher.app"; do
    if [[ -d "$candidate" ]]; then
        APP_PATH="$candidate"
        break
    fi
done

if [[ -z "$APP_PATH" ]]; then
    echo "Error: Minecraft Bedrock Launcher.app not found in /Applications or ~/Applications."
    exit 1
fi

ICNS_SRC=$(find "$APP_PATH/Contents/Resources" -maxdepth 1 -name "*.icns" 2>/dev/null | head -n 1 || true)
if [[ -z "$ICNS_SRC" ]]; then
    echo "Error: No .icns icon asset found inside $APP_PATH."
    exit 1
fi

cp "$ICNS_SRC" "$DATA_DIR/flarial.icns"
echo "Icon extracted successfully to: $DATA_DIR/flarial.icns"
