#!/usr/bin/env bash
# ## Parte 1 - macOS/macOS_flarial-auto.sh
set -e

SCRIPT_VERSION="1.1.7"
DATA_DIR="$HOME/Library/Application Support/flarial-auto"
CONFIG_FILE="$DATA_DIR/config.json"
LOG_FILE="$DATA_DIR/timings.log"
MOD_DIR="$DATA_DIR/mods"
LOCK_DIR="/tmp/flarial-auto-launcher.lockdir"

mkdir -p "$DATA_DIR" "$MOD_DIR"

if ! mkdir "$LOCK_DIR" 2>/dev/null; then
    exit 0
fi
trap 'rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT

SKIP_UPDATE=false
SILENT_MODE=false
FORCE_CONFIG=false

for arg in "$@"; do
    case "$arg" in
        --skip-update) SKIP_UPDATE=true ;;
        --silent) SILENT_MODE=true ;;
        --config) FORCE_CONFIG=true ;;
    esac
done

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

FOCUS_MODE="High priority"
GPU_MODE="High GPU performance"
OVERLAY_KEY="M"
QUICK_LAUNCH="false"
POWER_PROFILE="Balanced"

if [[ -f "$CONFIG_FILE" ]] && command -v python3 &>/dev/null; then
    eval "$(python3 -c '
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    print(f"FOCUS_MODE={d.get(\"FocusMode\", \"High priority\")!r}")
    print(f"GPU_MODE={d.get(\"GpuMode\", \"High GPU performance\")!r}")
    print(f"OVERLAY_KEY={d.get(\"OverlayKey\", \"M\")!r}")
    print(f"QUICK_LAUNCH={str(d.get(\"QuickLaunch\", False)).lower()!r}")
    print(f"POWER_PROFILE={d.get(\"PowerProfile\", \"Balanced\")!r}")
except Exception:
    pass
' "$CONFIG_FILE")"
fi

if [[ "$SKIP_UPDATE" == "false" ]] && command -v curl &>/dev/null && command -v python3 &>/dev/null; then
    SELF_DATA=$(curl -fsSL -m 5 -H "User-Agent: FlarialAutoMacOS" "https://github.com" 2>/dev/null || true)
    if [[ -n "$SELF_DATA" ]]; then
        UPDATE_INFO=$(python3 -c '
import json, sys
try:
    d = json.loads(sys.argv[1])
    tag = d.get("tag_name", "").lstrip("v").split("-")[0]
    url = next((a["browser_download_url"] for a in d.get("assets", []) if a["name"] == "macOS_flarial-auto.sh"), "")
    print(f"{tag}|{url}")
except Exception:
    print("|")
' "$SELF_DATA")
        REMOTE_VER="${UPDATE_INFO%%|*}"
        ASSET_URL="${UPDATE_INFO#*|}"
        if [[ -n "$REMOTE_VER" && -n "$ASSET_URL" && "$REMOTE_VER" != "$SCRIPT_VERSION" ]]; then
            ANS=$(osascript -e "display dialog \"A new version of Flarial Auto-Launcher ($REMOTE_VER) is available. Download and update now?\" with title \"Flarial Auto-Launcher Update\" buttons {\"No\", \"Yes\"} default button \"Yes\"" 2>/dev/null || true)
            if [[ "$ANS" == *"Yes"* ]]; then
                curl -fsSL "$ASSET_URL" -o "$0" && chmod +x "$0"
                log_msg "Self-updated to $REMOTE_VER"
                rmdir "$LOCK_DIR" 2>/dev/null || true
                exec "$0" --skip-update "$@"
            fi
        fi
    fi

    FLARIAL_DATA=$(curl -fsSL -m 6 -H "User-Agent: FlarialAutoMacOS" "https://github.com" 2>/dev/null || true)
    if [[ -n "$FLARIAL_DATA" ]]; then
        DYLIB_INFO=$(python3 -c '
import json, sys
try:
    d = json.loads(sys.argv[1])
    tag = d.get("tag_name", "")
    url = next((a["browser_download_url"] for a in d.get("assets", []) if a["name"].endswith(".dylib")), "")
    print(f"{tag}|{url}")
except Exception:
    print("|")
' "$FLARIAL_DATA")
        DYLIB_TAG="${DYLIB_INFO%%|*}"
        DYLIB_URL="${DYLIB_INFO#*|}"
        LOCAL_DYLIB_VER=$(cat "$MOD_DIR/.version" 2>/dev/null || true)
        if [[ -n "$DYLIB_URL" && "$DYLIB_TAG" != "$LOCAL_DYLIB_VER" ]]; then
            if curl -fsSL "$DYLIB_URL" -o "$MOD_DIR/libflarial.dylib.tmp"; then
                mv "$MOD_DIR/libflarial.dylib.tmp" "$MOD_DIR/libflarial.dylib"
                echo "$DYLIB_TAG" > "$MOD_DIR/.version"
                log_msg "Updated Flarial macOS module to $DYLIB_TAG"
            fi
        fi
    fi
fi

SKIP_GUI=false
if [[ "$SILENT_MODE" == "true" || "$QUICK_LAUNCH" == "true" ]] && [[ "$FORCE_CONFIG" == "false" ]]; then
    SKIP_GUI=true
fi

if [[ "$SKIP_GUI" == "false" ]]; then
    PRESET=$(osascript -e 'choose from list {"Competitive PvP", "Balanced", "Power Saver", "Custom"} with title "Flarial Auto-Launcher (macOS)" with prompt "Select a performance preset:" default items {"Competitive PvP"}' 2>/dev/null || echo "Balanced")
    [[ "$PRESET" == "false" ]] && exit 0

    case "$PRESET" in
        "Competitive PvP")
            POWER_PROFILE="Competitive PvP"; FOCUS_MODE="High priority"; GPU_MODE="Maximum GPU focus" ;;
        "Balanced")
            POWER_PROFILE="Balanced"; FOCUS_MODE="Medium priority"; GPU_MODE="High GPU performance" ;;
        "Power Saver")
            POWER_PROFILE="Power Saver"; FOCUS_MODE="No priority"; GPU_MODE="Default" ;;
        "Custom")
            POWER_PROFILE="Custom"
            CPU_PICK=$(osascript -e 'choose from list {"No priority", "Medium priority", "High priority", "Maximum priority"} with title "CPU Focus" with prompt "Select Minecraft CPU priority:" default items {"High priority"}' 2>/dev/null || echo "$FOCUS_MODE")
            [[ "$CPU_PICK" != "false" ]] && FOCUS_MODE="$CPU_PICK"

            GPU_PICK=$(osascript -e 'choose from list {"Default", "Balanced", "High GPU performance", "Maximum GPU focus"} with title "Metal / GPU Focus" with prompt "Select GPU performance mode:" default items {"High GPU performance"}' 2>/dev/null || echo "$GPU_MODE")
            [[ "$GPU_PICK" != "false" ]] && GPU_MODE="$GPU_PICK"

            KEY_PICK=$(osascript -e "text returned of (display dialog \"Enter single key for Option/Alt + Key HUD toggle:\" default answer \"$OVERLAY_KEY\" with title \"Telemetry HUD Hotkey\")" 2>/dev/null || echo "$OVERLAY_KEY")
            [[ -n "$KEY_PICK" ]] && OVERLAY_KEY="$KEY_PICK"
            ;;
    esac

    QL_ANS=$(osascript -e "display dialog \"Skip startup dialogs next time (Quick Launch)?\nYou can still adjust settings inside the HUD (Option+$OVERLAY_KEY).\" with title \"Quick Launch\" buttons {\"No\", \"Yes\"} default button \"No\"" 2>/dev/null || true)
    if [[ "$QL_ANS" == *"Yes"* ]]; then
        QUICK_LAUNCH="true"
    else
        QUICK_LAUNCH="false"
    fi
fi

if command -v python3 &>/dev/null; then
    python3 -c '
import json, sys
cfg = {
    "FocusMode": sys.argv[2],
    "GpuMode": sys.argv[3],
    "OverlayKey": sys.argv[4],
    "QuickLaunch": sys.argv[5] == "true",
    "PowerProfile": sys.argv[6]
}
json.dump(cfg, open(sys.argv[1], "w"), indent=2)
' "$CONFIG_FILE" "$FOCUS_MODE" "$GPU_MODE" "$OVERLAY_KEY" "$QUICK_LAUNCH" "$POWER_PROFILE"
fi
# ## Fim da Parte 1

# ## Parte 2 - macOS/macOS_flarial-auto.sh
APP_PATH=""
for candidate in "/Applications/Minecraft Bedrock Launcher.app" "$HOME/Applications/Minecraft Bedrock Launcher.app"; do
    if [[ -d "$candidate" ]]; then
        APP_PATH="$candidate"
        break
    fi
done

if [[ -z "$APP_PATH" ]]; then
    osascript -e 'display alert "Flarial Auto-Launcher" message "Minecraft Bedrock Launcher.app was not found in /Applications or ~/Applications." as critical' 2>/dev/null || echo "Error: Minecraft Bedrock Launcher.app not found."
    exit 1
fi

START_TS=$(python3 -c 'import time; print(int(time.time()*1000))' 2>/dev/null || date +%s000)

INJECTED="false"
if [[ -f "$MOD_DIR/libflarial.dylib" ]]; then
    export DYLD_INSERT_LIBRARIES="$MOD_DIR/libflarial.dylib"
    INJECTED="true"
fi

case "$GPU_MODE" in
    "High GPU performance")
        export MTL_HUD_ENABLED=0
        ;;
    "Maximum GPU focus")
        export MTL_HUD_ENABLED=0
        export QSG_RENDER_LOOP=basic
        ;;
esac

CAFFEINATE_PID=""
if command -v caffeinate &>/dev/null; then
    caffeinate -dims &
    CAFFEINATE_PID=$!
fi

LAUNCHER_BIN="$APP_PATH/Contents/MacOS/mcpelauncher-ui-qt"
if [[ -x "$LAUNCHER_BIN" ]]; then
    "$LAUNCHER_BIN" >/dev/null 2>&1 &
else
    open -a "$APP_PATH"
fi

MC_PID=""
for _ in $(seq 1 120); do
    MC_PID=$(pgrep -n -f "mcpelauncher-client" 2>/dev/null || true)
    if [[ -n "$MC_PID" ]]; then
        break
    fi
    sleep 0.25
done

END_TS=$(python3 -c 'import time; print(int(time.time()*1000))' 2>/dev/null || date +%s000)
ELAPSED_MS=$((END_TS - START_TS))

NICE_VAL=0
case "$FOCUS_MODE" in
    "Medium priority")  NICE_VAL=-5 ;;
    "High priority")    NICE_VAL=-10 ;;
    "Maximum priority") NICE_VAL=-15 ;;
esac

if [[ -n "$MC_PID" ]]; then
    renice -n "$NICE_VAL" -p "$MC_PID" &>/dev/null || true
    pkill -f "mcpelauncher-ui-qt" 2>/dev/null || true
    log_msg "LaunchReady=${ELAPSED_MS}ms | PID=$MC_PID | Injected=$INJECTED | CPU=$FOCUS_MODE (nice=$NICE_VAL) | GPU=$GPU_MODE | Hotkey=Option+$OVERLAY_KEY"
else
    [[ -n "$CAFFEINATE_PID" ]] && kill "$CAFFEINATE_PID" 2>/dev/null || true
    log_msg "LaunchTimeout=${ELAPSED_MS}ms | Injected=$INJECTED | CPU=$FOCUS_MODE | GPU=$GPU_MODE"
    exit 1
fi
# ## Fim da Parte 2

# ## Parte 3 - macOS/macOS_flarial-auto.sh
SESSION_START=$(date +%s)

if command -v python3 &>/dev/null; then
    python3 - "$MC_PID" "$OVERLAY_KEY" "$FOCUS_MODE" "$GPU_MODE" "$CONFIG_FILE" <<'PYEOF'
import sys, os, time, json, subprocess, threading, tkinter as tk
from tkinter import ttk, messagebox

mc_pid = int(sys.argv[1])
hotkey_name = sys.argv[2]
focus_mode = sys.argv[3]
gpu_mode = sys.argv[4]
config_file = sys.argv[5]

def pid_alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False

def get_cpu_pct(pid):
    try:
        out = subprocess.check_output(["ps", "-p", str(pid), "-o", "%cpu="], stderr=subprocess.DEVNULL, timeout=0.5).decode().strip()
        return float(out.replace(",", ".")) if out else 0.0
    except Exception:
        return 0.0

def get_udp_latency(pid):
    try:
        out = subprocess.check_output(["lsof", "-n", "-P", "-i", "UDP", "-a", "-p", str(pid)], stderr=subprocess.DEVNULL, timeout=0.8).decode()
        for line in out.splitlines():
            if "->" in line:
                remote = line.split("->")[1].split()[0]
                ip = remote.rsplit(":", 1)[0].strip("[]")
                if not ip.startswith(("127.", "0.0.0.0", "10.", "192.168.", "::")):
                    ping_out = subprocess.check_output(["ping", "-c", "1", "-t", "1", ip], stderr=subprocess.DEVNULL, timeout=1.2).decode()
                    for pl in ping_out.splitlines():
                        if "time=" in pl:
                            ms = pl.split("time=")[1].split()[0]
                            return f"{float(ms):.0f} ms", ip, float(ms)
    except Exception:
        pass
    return "Local", "", 0.0

root = tk.Tk()
root.title("Flarial Telemetry HUD")
root.geometry("265x142+18+28")
root.overrideredirect(True)
root.attributes("-topmost", True)
root.attributes("-alpha", 0.88)
root.configure(bg="#141418")

hud_visible = False
root.withdraw()

lbl_title = tk.Label(root, text=f"FLARIAL MONITOR (Opt+{hotkey_name})", font=("Helvetica", 9, "bold"), fg="#82b4ff", bg="#141418", anchor="w")
lbl_title.place(x=12, y=8, width=240, height=18)

lbl_metrics = tk.Label(root, text="FPS: Active\nCPU: -- %\nGPU: Metal\nLAT: Local", font=("Menlo", 10, "bold"), fg="#ffffff", bg="#141418", justify="left", anchor="nw")
lbl_metrics.place(x=12, y=30, width=240, height=76)

def toggle_hud():
    global hud_visible
    hud_visible = not hud_visible
    if hud_visible:
        root.deiconify()
        root.lift()
    else:
        root.withdraw()

def open_settings():
    global focus_mode, gpu_mode
    win = tk.Toplevel(root)
    win.title("Flarial Live Settings")
    win.geometry("310x185")
    win.attributes("-topmost", True)
    win.configure(bg="#1c1c20")

    tk.Label(win, text="CPU Focus:", fg="white", bg="#1c1c20").place(x=18, y=20)
    cpu_cb = ttk.Combobox(win, values=["No priority", "Medium priority", "High priority", "Maximum priority"], state="readonly")
    cpu_cb.set(focus_mode)
    cpu_cb.place(x=110, y=18, width=175)

    tk.Label(win, text="GPU Focus:", fg="white", bg="#1c1c20").place(x=18, y=58)
    gpu_cb = ttk.Combobox(win, values=["Default", "Balanced", "High GPU performance", "Maximum GPU focus"], state="readonly")
    gpu_cb.set(gpu_mode)
    gpu_cb.place(x=110, y=56, width=175)

    def apply_live():
        global focus_mode, gpu_mode
        focus_mode = cpu_cb.get()
        gpu_mode = gpu_cb.get()
        nice_map = {"No priority": "0", "Medium priority": "-5", "High priority": "-10", "Maximum priority": "-15"}
        subprocess.run(["renice", "-n", nice_map.get(focus_mode, "-10"), "-p", str(mc_pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            d = json.load(open(config_file)) if os.path.exists(config_file) else {}
            d["FocusMode"] = focus_mode
            d["GpuMode"] = gpu_mode
            json.dump(d, open(config_file, "w"), indent=2)
        except Exception:
            pass
        win.destroy()

    tk.Button(win, text="Apply", command=apply_live, bg="#373741", fg="white", relief="flat").place(x=105, y=115, width=95, height=30)

btn_cfg = tk.Button(root, text="Settings", font=("Helvetica", 8), command=open_settings, bg="#2d2d37", fg="white", relief="flat")
btn_cfg.place(x=185, y=108, width=68, height=22)

def hotkey_watcher():
    try:
        import Quartz
        target_char = hotkey_name.lower()
        def callback(proxy, event_type, event, refcon):
            if event_type == Quartz.kCGEventKeyDown:
                flags = Quartz.CGEventGetFlags(event)
                opt_down = (flags & Quartz.kCGEventFlagMaskAlternate) != 0
                if opt_down:
                    keycode = Quartz.CGEventGetIntegerValueField(event, Quartz.kCGKeyboardEventKeycode)
                    keymap = {"m": 46, "f": 3, "g": 5, "h": 4, "o": 31, "p": 35, "k": 40, "l": 37, "insert": 114, "home": 115}
                    if keycode == keymap.get(target_char, 46):
                        root.after(0, toggle_hud)
            return event
        tap = Quartz.CGEventTapCreate(Quartz.kCGSessionEventTap, Quartz.kCGHeadInsertEventTap, Quartz.kCGEventTapOptionListenOnly, Quartz.CGEventMaskBit(Quartz.kCGEventKeyDown), callback, None)
        if tap:
            source = Quartz.CFMachPortCreateRunLoopSource(None, tap, 0)
            Quartz.CFRunLoopAddSource(Quartz.CFRunLoopGetCurrent(), source, Quartz.kCFRunLoopCommonModes)
            Quartz.CGEventTapEnable(tap, True)
            Quartz.CFRunLoopRun()
    except Exception:
        pass

threading.Thread(target=hotkey_watcher, daemon=True).start()
root.bind(f"<Option-KeyPress-{hotkey_name.lower()}>", lambda e: toggle_hud())

cores = os.cpu_count() or 1
warned_ips = set()

def tick():
    if not pid_alive(mc_pid):
        root.quit()
        return
    cpu_pct = min(100.0, max(0.0, get_cpu_pct(mc_pid) / cores))
    lat_str, srv_ip, ms_val = get_udp_latency(mc_pid)
    if srv_ip and ms_val >= 95.0 and srv_ip not in warned_ips:
        warned_ips.add(srv_ip)
        if messagebox.askyesno("High Region Latency", f"High latency server detected ({ms_val:.0f} ms - {srv_ip}).\nBoost process scheduling priority?"):
            subprocess.run(["renice", "-n", "-15", "-p", str(mc_pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    if hud_visible:
        lbl_metrics.config(text=f"FPS: Active\nCPU: {cpu_pct:.1f} %\nGPU: {gpu_mode}\nLAT: {lat_str}")
    root.after(1000, tick)

root.after(1000, tick)
root.mainloop()
PYEOF
fi

[[ -n "$CAFFEINATE_PID" ]] && kill "$CAFFEINATE_PID" 2>/dev/null || true

SESSION_END=$(date +%s)
DURATION_SEC=$((SESSION_END - SESSION_START))
DURATION_FMT="$((DURATION_SEC / 3600))h $(((DURATION_SEC % 3600) / 60))m $((DURATION_SEC % 60))s"

BACKUP_STATUS="Skipped"
WORLD_DIR="$HOME/Library/Application Support/mcpelauncher/games/com.mojang/minecraftWorlds"
BACKUP_DIR="$DATA_DIR/Backups"
mkdir -p "$BACKUP_DIR"

if [[ -d "$WORLD_DIR" ]]; then
    ZIP_PATH="$BACKUP_DIR/Flarial_MC_Backup_$(date '+%Y%m%d_%H%M%S').tar.gz"
    if tar -czf "$ZIP_PATH" -C "$(dirname "$WORLD_DIR")" "$(basename "$WORLD_DIR")" "$CONFIG_FILE" 2>/dev/null; then
        ls -1t "$BACKUP_DIR"/Flarial_MC_Backup_*.tar.gz 2>/dev/null | tail -n +4 | xargs -r rm -f
        BACKUP_STATUS="Saved (3 max kept)"
    else
        BACKUP_STATUS="Failed"
    fi
fi

rm -rf "$HOME/Library/Caches/mcpelauncher"* 2>/dev/null || true

log_msg "SessionEnd | Profile=$POWER_PROFILE | Duration=$DURATION_FMT | Backup=$BACKUP_STATUS"

osascript -e "display dialog \"Playtime: $DURATION_FMT\nProfile: $POWER_PROFILE ($FOCUS_MODE / $GPU_MODE)\nWorld & Config Backup: $BACKUP_STATUS\" with title \"Flarial Auto-Launcher - Session Summary\" buttons {\"Done\"} default button \"Done\"" 2>/dev/null || true

rmdir "$LOCK_DIR" 2>/dev/null || true
# ## Fim da Parte 3
