#!/usr/bin/env bash
# macOS/macOS_install.sh
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE}")" && pwd)"
DATA_DIR="$HOME/Library/Application Support/flarial-auto"
APP_BUNDLE="$HOME/Applications/Flarial Auto-Launcher.app"

mkdir -p "$DATA_DIR" "$HOME/Applications"

if [[ ! -f "$SCRIPT_DIR/macOS_flarial-auto.sh" ]]; then
    echo "Error: macOS_flarial-auto.sh not found in $SCRIPT_DIR"
    exit 1
fi

cp "$SCRIPT_DIR/macOS_flarial-auto.sh" "$DATA_DIR/macOS_flarial-auto.sh"
chmod +x "$DATA_DIR/macOS_flarial-auto.sh"

if [[ ! -f "$DATA_DIR/flarial.icns" && -f "$SCRIPT_DIR/macOS_extract_icon.sh" ]]; then
    bash "$SCRIPT_DIR/macOS_extract_icon.sh" 2>/dev/null || true
fi

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cat > "$APP_BUNDLE/Contents/MacOS/FlarialAutoLauncher" <<EOF
#!/usr/bin/env bash
exec /bin/bash "$DATA_DIR/macOS_flarial-auto.sh" "\$@"
EOF
chmod +x "$APP_BUNDLE/Contents/MacOS/FlarialAutoLauncher"

ICON_ENTRY=""
if [[ -f "$DATA_DIR/flarial.icns" ]]; then
    cp "$DATA_DIR/flarial.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
    ICON_ENTRY="<key>CFBundleIconFile</key><string>AppIcon</string>"
fi

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://apple.com">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>FlarialAutoLauncher</string>
    <key>CFBundleIdentifier</key><string>com.davicamposplayer.flarialautolauncher</string>
    <key>CFBundleName</key><string>Flarial Auto-Launcher</string>
    <key>CFBundleVersion</key><string>1.1.7</string>
    <key>LSUIElement</key><true/>
    $ICON_ENTRY
</dict>
</plist>
EOF

if [[ -d "$HOME/Desktop" ]]; then
    ln -sfn "$APP_BUNDLE" "$HOME/Desktop/Flarial Auto-Launcher"
fi

echo "Installed successfully to $DATA_DIR"
echo "App bundle created at $APP_BUNDLE"
