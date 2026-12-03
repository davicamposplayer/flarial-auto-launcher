#!/usr/bin/env bash
# ## Parte 1 - Linux/flarial-auto.sh
set -e

SCRIPT_VERSION="1.20"
DATA_DIR="$HOME/.local/share/flarial-auto"
CONFIG_FILE="$DATA_DIR/config.json"
LOG_FILE="$DATA_DIR/timings.log"
MOD_DIR="$DATA_DIR/mods"
LOCK_FILE="/tmp/flarial-auto-launcher.lock"

mkdir -p "$DATA_DIR" "$MOD_DIR"

exec 200>"$LOCK_FILE"
flock -n 200 || exit 0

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
    SELF_DATA=$(curl -fsSL -m 5 -H "User-Agent: FlarialAutoLinux" "https://github.com" 2>/dev/null || true)
    if [[ -n "$SELF_DATA" ]]; then
        UPDATE_INFO=$(python3 -c '
import json, sys
try:
    d = json.loads(sys.argv[1])
    tag = d.get("tag_name", "").lstrip("v").split("-")[0]
    url = next((a["browser_download_url"] for a in d.get("assets", []) if a["name"] == "flarial-auto.sh"), "")
    print(f"{tag}|{url}")
except Exception:
    print("|")
' "$SELF_DATA")
        REMOTE_VER="${UPDATE_INFO%%|*}"
        ASSET_URL="${UPDATE_INFO#*|}"
        if [[ -n "$REMOTE_VER" && -n "$ASSET_URL" && "$REMOTE_VER" != "$SCRIPT_VERSION" ]]; then
            if command -v zenity &>/dev/null && zenity --question --title="Flarial Auto-Launcher Update" --text="New version ($REMOTE_VER) available.\nDownload and restart now?" 2>/dev/null; then
                curl -fsSL "$ASSET_URL" -o "$0" && chmod +x "$0"
                log_msg "Self-updated to $REMOTE_VER"
                exec "$0" --skip-update "$@"
            fi
        fi
    fi

    FLARIAL_DATA=$(curl -fsSL -m 6 -H "User-Agent: FlarialAutoLinux" "https://github.com" 2>/dev/null || true)
    if [[ -n "$FLARIAL_DATA" ]]; then
        SO_INFO=$(python3 -c '
import json, sys
try:
    d = json.loads(sys.argv[1])
    tag = d.get("tag_name", "")
    url = next((a["browser_download_url"] for a in d.get("assets", []) if a["name"].endswith(".so")), "")
    print(f"{tag}|{url}")
except Exception:
    print("|")
' "$FLARIAL_DATA")
        SO_TAG="${SO_INFO%%|*}"
        SO_URL="${SO_INFO#*|}"
        LOCAL_SO_VER=$(cat "$MOD_DIR/.version" 2>/dev/null || true)
        if [[ -n "$SO_URL" && "$SO_TAG" != "$LOCAL_SO_VER" ]]; then
            if curl -fsSL "$SO_URL" -o "$MOD_DIR/libflarial.so.tmp"; then
                mv "$MOD_DIR/libflarial.so.tmp" "$MOD_DIR/libflarial.so"
                echo "$SO_TAG" > "$MOD_DIR/.version"
                log_msg "Updated Flarial Linux module to $SO_TAG"
            fi
        fi
    fi
fi

SKIP_GUI=false
if [[ "$SILENT_MODE" == "true" || "$QUICK_LAUNCH" == "true" ]] && [[ "$FORCE_CONFIG" == "false" ]]; then
    SKIP_GUI=true
fi

if [[ "$SKIP_GUI" == "false" ]] && command -v zenity &>/dev/null; then
    PRESET=$(zenity --list --radiolist \
        --title="Flarial Auto-Launcher (Linux)" \
        --text="Choose a performance preset or custom mode:" \
        --column="Select" --column="Preset" --column="Details" \
        TRUE "Competitive PvP" "High CPU priority, dedicated GPU offload & performance governor" \
        FALSE "Balanced" "Medium CPU priority & standard GPU acceleration" \
        FALSE "Power Saver" "Normal CPU priority & integrated GPU" \
        FALSE "Custom" "Pick CPU, GPU & HUD hotkey manually" \
        --width=520 --height=260 2>/dev/null || echo "Balanced")

    case "$PRESET" in
        "Competitive PvP")
            POWER_PROFILE="Competitive PvP"; FOCUS_MODE="High priority"; GPU_MODE="Maximum GPU focus" ;;
        "Balanced")
            POWER_PROFILE="Balanced"; FOCUS_MODE="Medium priority"; GPU_MODE="High GPU performance" ;;
        "Power Saver")
            POWER_PROFILE="Power Saver"; FOCUS_MODE="No priority"; GPU_MODE="Default" ;;
        "Custom")
            POWER_PROFILE="Custom"
            FOCUS_MODE=$(zenity --list --radiolist --title="CPU Focus" --text="Select Minecraft CPU priority:" \
                --column="" --column="Level" \
                FALSE "No priority" FALSE "Medium priority" TRUE "High priority" FALSE "Maximum priority" \
                --width=340 --height=230 2>/dev/null || echo "$FOCUS_MODE")
            GPU_MODE=$(zenity --list --radiolist --title="GPU Focus" --text="Select GPU offload mode:" \
                --column="" --column="Mode" \
                FALSE "Default" FALSE "Balanced" TRUE "High GPU performance" FALSE "Maximum GPU focus" \
                --width=340 --height=230 2>/dev/null || echo "$GPU_MODE")
            OVERLAY_KEY=$(zenity --entry --title="Telemetry HUD Hotkey" \
                --text="Enter single key for Alt + Key HUD toggle (e.g. M, F, H, Insert):" \
                --entry-text="$OVERLAY_KEY" --width=340 2>/dev/null || echo "$OVERLAY_KEY")
            ;;
    esac

    if zenity --question --title="Quick Launch" --text="Skip startup dialogs next time (Quick Launch)?\nYou can still change settings inside the HUD (Alt+$OVERLAY_KEY)." --width=380 2>/dev/null; then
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

# ## Parte 2 - Linux/flarial-auto.sh
if ! command -v flatpak &>/dev/null || ! flatpak info io.mrarm.mcpelauncher &>/dev/null; then
    command -v zenity &>/dev/null && zenity --error --title="Flarial Auto-Launcher" --text="Minecraft Bedrock Launcher Flatpak (io.mrarm.mcpelauncher) was not found." 2>/dev/null || echo "Error: io.mrarm.mcpelauncher Flatpak not found."
    exit 1
fi

START_TS=$(date +%s%3N)

# Build Flatpak environment overrides for GPU offload and Flarial module injection
FP_ARGS=("--filesystem=$DATA_DIR:ro")

case "$GPU_MODE" in
    "High GPU performance"|"Maximum GPU focus")
        FP_ARGS+=("--env=DRI_PRIME=1" "--env=__NV_PRIME_RENDER_OFFLOAD=1" "--env=__GLX_VENDOR_LIBRARY_NAME=nvidia" "--env=__VK_LAYER_NV_optimus=NVIDIA_only")
        if [[ "$GPU_MODE" == "Maximum GPU focus" ]]; then
            FP_ARGS+=("--env=vblank_mode=0" "--env=__GL_SYNC_TO_VBLANK=0")
        fi
        ;;
    "Balanced")
        FP_ARGS+=("--env=DRI_PRIME=1")
        ;;
esac

INJECTED="false"
if [[ -f "$MOD_DIR/libflarial.so" ]]; then
    FP_ARGS+=("--env=LD_PRELOAD=$MOD_DIR/libflarial.so")
    INJECTED="true"
fi

# Switch CPU governor to performance when Competitive PvP is active (if passwordless/cpupower available)
ORIG_GOVERNOR=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || true)
if [[ "$POWER_PROFILE" == "Competitive PvP" ]] && command -v powerprofilesctl &>/dev/null; then
    ORIG_PPD=$(powerprofilesctl get 2>/dev/null || true)
    powerprofilesctl set performance 2>/dev/null || true
elif [[ "$POWER_PROFILE" == "Power Saver" ]] && command -v powerprofilesctl &>/dev/null; then
    ORIG_PPD=$(powerprofilesctl get 2>/dev/null || true)
    powerprofilesctl set power-saver 2>/dev/null || true
fi

LAUNCH_PREFIX=()
if command -v gamemoderun &>/dev/null && [[ "$FOCUS_MODE" == "High priority" || "$FOCUS_MODE" == "Maximum priority" ]]; then
    LAUNCH_PREFIX+=("gamemoderun")
fi

"${LAUNCH_PREFIX[@]}" flatpak run "${FP_ARGS[@]}" io.mrarm.mcpelauncher &
FP_WRAPPER_PID=$!

# Wait for mcpelauncher-client process to spawn
MC_PID=""
for _ in $(seq 1 120); do
    MC_PID=$(pgrep -n -f "mcpelauncher-client" 2>/dev/null || true)
    if [[ -n "$MC_PID" ]]; then
        break
    fi
    sleep 0.25
done

END_TS=$(date +%s%3N)
ELAPSED_MS=$((END_TS - START_TS))

NICE_VAL=0
case "$FOCUS_MODE" in
    "Medium priority") NICE_VAL=-5 ;;
    "High priority")   NICE_VAL=-10 ;;
    "Maximum priority") NICE_VAL=-15 ;;
esac

if [[ -n "$MC_PID" ]]; then
    renice -n "$NICE_VAL" -p "$MC_PID" &>/dev/null || true
    log_msg "LaunchReady=${ELAPSED_MS}ms | PID=$MC_PID | Injected=$INJECTED | CPU=$FOCUS_MODE (nice=$NICE_VAL) | GPU=$GPU_MODE | Hotkey=Alt+$OVERLAY_KEY"
else
    log_msg "LaunchTimeout=${ELAPSED_MS}ms | Injected=$INJECTED | CPU=$FOCUS_MODE | GPU=$GPU_MODE"
    exit 1
fi
# ## Fim da Parte 2

# ## Parte 3 - Linux/flarial-auto.sh
SESSION_START=$(date +%s)

if command -v python3 &>/dev/null; then
    python3 - "$MC_PID" "$OVERLAY_KEY" "$FOCUS_MODE" "$GPU_MODE" "$CONFIG_FILE" "$DATA_DIR" <<'PYEOF'
import sys, os, time, json, subprocess, threading, tkinter as tk
from tkinter import ttk, messagebox

mc_pid = int(sys.argv[1])
hotkey_name = sys.argv[2]
focus_mode = sys.argv[3]
gpu_mode = sys.argv[4]
config_file = sys.argv[5]
data_dir = sys.argv[6]

def pid_alive(pid):
    return os.path.exists(f"/proc/{pid}")

def get_cpu_pct(pid):
    try:
        with open(f"/proc/{pid}/stat") as f:
            parts = f.read().split()
            utime, stime = int(parts[13]), int(parts[14])
        with open("/proc/stat") as f:
            cpu_parts = [int(x) for x in f.readline().split()[1:]]
            total = sum(cpu_parts)
        return utime + stime, total
    except Exception:
        return 0, 0

def get_gpu_pct():
    try:
        out = subprocess.check_output(["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"], stderr=subprocess.DEVNULL, timeout=0.5).decode().strip()
        if out:
            return f"{float(out.splitlines()[0]):.0f} %"
    except Exception:
        pass
    for card in ("card0", "card1"):
        p = f"/sys/class/drm/{card}/device/gpu_busy_percent"
        if os.path.exists(p):
            try:
                return f"{open(p).read().strip()} %"
            except Exception:
                pass
    return "N/A"

def get_udp_latency(pid):
    try:
        out = subprocess.check_output(["ss", "-u", "-n", "-p"], stderr=subprocess.DEVNULL, timeout=0.6).decode()
        for line in out.splitlines():
            if f"pid={pid}," in line:
                cols = line.split()
                for c in cols:
                    if ":" in c and not c.startswith(("127.", "0.0.0.0", "10.", "192.168.", "[::", "*:")):
                        ip = c.rsplit(":", 1)[0].strip("[]")
                        ping_out = subprocess.check_output(["ping", "-c", "1", "-W", "1", ip], stderr=subprocess.DEVNULL, timeout=1.2).decode()
                        for pl in ping_out.splitlines():
                            if "time=" in pl:
                                ms = pl.split("time=")[1].split()[0]
                                return f"{float(ms):.0f} ms", ip, float(ms)
    except Exception:
        pass
    return "Local", "", 0.0

root = tk.Tk()
root.title("Flarial Telemetry HUD")
root.geometry("265x142+18+18")
root.overrideredirect(True)
root.attributes("-topmost", True)
root.attributes("-alpha", 0.88)
root.configure(bg="#141418")

hud_visible = False
root.withdraw()

lbl_title = tk.Label(root, text=f"FLARIAL MONITOR (Alt+{hotkey_name})", font=("Sans", 8, "bold"), fg="#82b4ff", bg="#141418", anchor="w")
lbl_title.place(x=12, y=8, width=240, height=18)

lbl_metrics = tk.Label(root, text="FPS: Active\nCPU: -- %\nGPU: -- %\nLAT: Local", font=("Monospace", 9, "bold"), fg="#ffffff", bg="#141418", justify="left", anchor="nw")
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

btn_cfg = tk.Button(root, text="Settings", font=("Sans", 7), command=open_settings, bg="#2d2d37", fg="white", relief="flat")
btn_cfg.place(x=185, y=108, width=68, height=22)

# Global X11/evdev-safe hotkey listener via xbindkeys/xinput/tkinter fallback
def hotkey_watcher():
    target_key = hotkey_name.lower()
    if target_key == "insert":
        target_key = "Insert"
    try:
        from Xlib import X, display
        from Xlib.ext import record
        from Xlib.protocol import rq
        disp = display.Display()
        alt_pressed = False
        keysym = disp.keysym_to_keycode(ord(target_key[0])) if len(target_key) == 1 else 118
        def handler(reply):
            nonlocal alt_pressed
            data = reply.data
            while len(data):
                event, data = rq.EventField(None).parse_binary_value(data, disp.display, None, None)
                if event.type in (X.KeyPress, X.KeyRelease):
                    pressed = (event.type == X.KeyPress)
                    if event.detail in (64, 108):
                        alt_pressed = pressed
                    elif event.detail == keysym and pressed and alt_pressed:
                        root.after(0, toggle_hud)
        ctx = disp.record_create_context(0, [record.AllClients], [{"core_requests": (0,0), "core_replies": (0,0), "ext_requests": (0,0,0,0), "ext_replies": (0,0,0,0), "delivered_events": (0,0), "device_events": (X.KeyPress, X.KeyRelease), "errors": (0,0), "client_started": False, "client_died": False}])
        disp.record_enable_context(ctx, handler)
    except Exception:
        pass

threading.Thread(target=hotkey_watcher, daemon=True).start()
root.bind(f"<Alt-KeyPress-{hotkey_name.lower()}>", lambda e: toggle_hud())

prev_proc, prev_tot = get_cpu_pct(mc_pid)
cores = os.cpu_count() or 1
warned_ips = set()

def tick():
    global prev_proc, prev_tot
    if not pid_alive(mc_pid):
        root.quit()
        return
    cur_proc, cur_tot = get_cpu_pct(mc_pid)
    d_tot = cur_tot - prev_tot
    cpu_pct = min(100.0, max(0.0, ((cur_proc - prev_proc) / d_tot) * 100.0 * cores)) if d_tot > 0 else 0.0
    prev_proc, prev_tot = cur_proc, cur_tot

    gpu_str = get_gpu_pct()
    lat_str, srv_ip, ms_val = get_udp_latency(mc_pid)
    if srv_ip and ms_val >= 95.0 and srv_ip not in warned_ips:
        warned_ips.add(srv_ip)
        if messagebox.askyesno("High Region Latency", f"High latency server detected ({ms_val:.0f} ms - {srv_ip}).\nBoost network socket priority?"):
            subprocess.run(["renice", "-n", "-15", "-p", str(mc_pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    if hud_visible:
        lbl_metrics.config(text=f"FPS: Active\nCPU: {cpu_pct:.1f} %\nGPU: {gpu_str}\nLAT: {lat_str}")
    root.after(1000, tick)

root.after(1000, tick)
root.mainloop()
PYEOF
fi

# Restore power profile if changed
if [[ -n "$ORIG_PPD" ]] && command -v powerprofilesctl &>/dev/null; then
    powerprofilesctl set "$ORIG_PPD" 2>/dev/null || true
fi

# Post-session backup (keep 3 most recent)
SESSION_END=$(date +%s)
DURATION_SEC=$((SESSION_END - SESSION_START))
DURATION_FMT="$((DURATION_SEC / 3600))h $(((DURATION_SEC % 3600) / 60))m $((DURATION_SEC % 60))s"

BACKUP_STATUS="Skipped"
WORLD_DIR="$HOME/.var/app/io.mrarm.mcpelauncher/data/mcpelauncher/games/com.mojang/minecraftWorlds"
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

# Clear Flatpak temporary cache
rm -rf "$HOME/.var/app/io.mrarm.mcpelauncher/cache/"* 2>/dev/null || true

log_msg "SessionEnd | Profile=$POWER_PROFILE | Duration=$DURATION_FMT | Backup=$BACKUP_STATUS"

if command -v zenity &>/dev/null; then
    zenity --info --title="Flarial Auto-Launcher - Session Summary" \
        --text="Playtime: $DURATION_FMT\nProfile: $POWER_PROFILE ($FOCUS_MODE / $GPU_MODE)\nWorld & Config Backup: $BACKUP_STATUS" \
        --width=340 2>/dev/null || true
fi

flock -u 200
rm -f "$LOCK_FILE"
# ## Fim da Parte 3
