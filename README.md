# Flarial Auto-Launcher

• An **automated** launcher and **performance** suite for **Flarial Client** (Minecraft Bedrock UWP on Windows, Flatpak `mcpelauncher` on Linux, and `Minecraft Bedrock Launcher.app` on macOS). It handles **silent startup**, **dual self/client auto-updates**, **UI Automation / native module launch triggering**, **quick performance profiles**, **CPU/GPU prioritization**, **high-latency server optimization**, an **in-game telemetry HUD**, and a **summary** after Minecraft closes.

---
> [!NOTE]
> ### This script is ***not*** affiliated ***with nor*** has `Flarial` contribution

---
> [!TIP]
> ## Tutorial
>
> ### How to install *Flarial*
>
>
>
> https://github.com/user-attachments/assets/5b7dde8b-b626-4075-8b79-4bfaff88cda5



---
## Features

* **Single-Instance Guard**: Prevents duplicate launcher processes simultaneously (`Mutex` on Windows, `flock` on Linux, atomic lock directory on macOS).
* **Dual Auto-Updater**: Checks `davicamposplayer/flarial-auto-launcher` and `flarialmc/Flarial.Launcher` GitHub Releases on startup to update the launcher and client modules automatically.
* **Quick Presets & Quick Launch (`-Silent` / `--silent`)**:
  * One-click presets (`Competitive PvP`, `Balanced`, `Power Saver`) configuring CPU priority, GPU preference/offload, and system power plans (restoring your original plan on exit, or keeping Macs awake via `caffeinate`).
  * Optional **Quick Launch** mode (`Skip startup dialogs next time`) using your saved preferences.
* **Hybrid Launch Automation (Windows) & Native Injection (Linux / macOS)**:
   ### **Windows**:
  * Locates the UWP package via `Get-StartApps`, triggers **Launch** via UI Automation (with a DPI-aware Win32 mouse fallback), and minimizes the launcher immediately.
  ### **Linux**:
  * Launches `io.mrarm.mcpelauncher` (Flatpak) with `LD_PRELOAD` injection, `gamemoderun`, and `renice`.
  ### **macOS**:
  * Launches `Minecraft Bedrock Launcher.app` (`mcpelauncher-macos`) with `DYLD_INSERT_LIBRARIES` injection, `caffeinate` anti-sleep protection, and `renice`.
* **CPU & GPU Focus GUIs**:
  * **CPU Priority**: `No priority`, `Medium priority`, `High priority`, or `Maximum priority` (`RealTime` / `nice -15`).
  * **GPU Preference**: Windows DirectX `UserGpuPreferences` (`Default`, `Balanced`, `High GPU performance`, `Maximum GPU focus`), Linux GPU offload (`DRI_PRIME=1` / NVIDIA Prime), or macOS Metal tuning.
* **In-Game Telemetry HUD (`Alt + Hotkey` / `Option + Hotkey`)**:
  * Configurable hotkey (`Alt + M` / `Option + M` by default) showing live **FPS**, **CPU %**, **GPU %**, and **Server Latency (ms)** (`Local` in singleplayer), plus a **Live Settings** panel.
* **Cross-Region Latency Enhancer**: Detects high-ping UDP server endpoints (`>= 95 ms`) and prompts to enable `0.5ms` Windows timers (`NtSetTimerResolution`) and low-latency TCP flags, or elevated socket scheduling on Linux and macOS.
* **Module Verification & Auto-Close**: Closes the Flarial Launcher and host console on Windows once the DLL injects, or closes the `mcpelauncher` Qt wrapper once the client spawns on Linux/macOS.
* **Post-Session Cleanup & Auto-Backup**: Restores power schemes, trims RAM (`EmptyWorkingSet`), clears caches, backs up worlds and configs (3 max kept), and shows a session summary.

---

## Repository Structure

### Windows (Root)
* `FlarialAuto.ps1` — **Main automation, GUI, Telemetry HUD, and session management script.**
* `Install.ps1` — Copies the script to `%LOCALAPPDATA%\Flarial` and creates a Desktop shortcut.
* `Extract_Icon.ps1` — Extracts the `.ico` from the Flarial MSIX package **(optional).**
* `Uninstall.ps1` — Removes `%LOCALAPPDATA%\Flarial` and the Desktop shortcut.
* `LICENSE` — **MIT License.**

### Linux (`Linux/`)
* `Linux/flarial-auto.sh` — **Native Bash + Python/Tkinter launcher, `zenity` GUI, Telemetry HUD, and session manager for `io.mrarm.mcpelauncher` (Flatpak).**
* `Linux/install.sh` — Installs to `~/.local/share/flarial-auto` and creates `.desktop` shortcuts.
* `Linux/extract_icon.sh` — Extracts the `.png` icon from the `mcpelauncher` Flatpak **(optional).**
* `Linux/uninstall.sh` — Removes `~/.local/share/flarial-auto` and `.desktop` shortcuts.

### macOS (`macOS/`)
* `macOS/macOS_flarial-auto.sh` — **Native Bash + AppleScript (`osascript`) + Python/Tkinter launcher, Telemetry HUD, and session manager for `Minecraft Bedrock Launcher.app`.**
* `macOS/macOS_install.sh` — Installs to `~/Library/Application Support/flarial-auto` and creates `Flarial Auto-Launcher.app` in `~/Applications` and Desktop.
* `macOS/macOS_extract_icon.sh` — Extracts the `.icns` icon from `Minecraft Bedrock Launcher.app` **(optional).**
* `macOS/macOS_uninstall.sh` — Removes `~/Library/Application Support/flarial-auto`, the `.app` bundle, and Desktop shortcut.

---

## Installation

### Windows
1. Extract all files into the same folder *(optional: run `Extract_Icon.ps1` or place your own `flarial.ico` in `%LOCALAPPDATA%\Flarial`)*.
2. Right-click `Install.ps1` and select **`Run with PowerShell`** (or run in a terminal):
```powershell
powershell.exe -ExecutionPolicy Bypass -File ".\Install.ps1"
```
3. Launch **Flarial Auto-Launcher** from your Desktop shortcut.

### Linux (Flatpak `mcpelauncher`)
1. Ensure `flatpak` (`io.mrarm.mcpelauncher`), `python3` (`python3-tk`), `zenity`, and `curl` are installed *(optional: run `bash Linux/extract_icon.sh`)*.
2. Run the installer:
```bash
cd Linux && chmod +x *.sh && ./install.sh
```

### macOS (`mcpelauncher-macos`)
1. Ensure `Minecraft Bedrock Launcher.app` is in `/Applications` or `~/Applications`, with `python3` (`tkinter`) and `curl` *(optional: run `bash macOS/macOS_extract_icon.sh`)*.
2. Run the installer:
```bash
cd macOS && chmod +x *.sh && ./macOS_install.sh
```

---

## Command-Line Flags

* **Windows (`FlarialAuto.ps1`)**: `-SkipUpdate`, `-NoHighPriority`, `-Silent`, `-Config`
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Flarial\FlarialAuto.ps1" -Silent
```
* **Linux (`flarial-auto.sh`) & macOS (`macOS_flarial-auto.sh`)**: `--skip-update`, `--silent`, `--config`
```bash
bash "\$HOME/.local/share/flarial-auto/flarial-auto.sh" --silent
bash "\$HOME/Library/Application Support/flarial-auto/macOS_flarial-auto.sh" --silent
```

---

## Logs, Config & Backups

**All** `runtime data` is stored in `%LOCALAPPDATA%\Flarial\` (**Windows**), `~/.local/share/flarial-auto/` (**Linux**), or `~/Library/Application Support/flarial-auto/` (**macOS**):
* `config.json` — Persists preset, CPU/GPU focus, HUD hotkey, and Quick Launch preference.
* `timings.log` — Records startup telemetry (`LaunchBtnReady`, `ClientInject`, applied priorities, and session summaries).
* `Backups\` — Stores compressed `.zip` / `.tar.gz` backups of `minecraftWorlds` and Flarial settings (up to 3 rolling backups).
* `mods/` *(Linux/macOS)* — Stores downloaded `libflarial.so` or `libflarial.dylib` modules.

---

## Requirements

* **Windows**: **Windows 10/11**, **Minecraft for Windows** (`Bedrock UWP`), **Flarial Launcher** (`MSIX`), **`PowerShell 5.1+`**
* **Linux**: **Flatpak** (`io.mrarm.mcpelauncher`), **`python3`** (`python3-tk`), **`zenity`**, **`curl`**
* **macOS**: **macOS 12+** (Apple Silicon & Intel), **`mcpelauncher-macos`**, **`python3`** (`tkinter`), **`curl`**

---
> [!NOTE]
> ## License
> **This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.**
