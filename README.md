# Flarial Auto-Launcher

• An **automated** launcher and **performance** suite for **Flarial Client** (Minecraft Bedrock UWP on Windows, and Flatpak `mcpelauncher` on Linux). It handles **silent startup**, **dual self/client auto-updates**, **UI Automation / Win32 launch triggering**, **quick performance profiles**, **CPU/GPU prioritization**, **high-latency server optimization**, an **in-game telemetry HUD**, and a **summary** after Minecraft closes.

---

## Tutorial (How to install Flarial)
```ini

                            https://github.com/user-attachments/assets/4903d5cf-f8d9-4ed7-91f5-4671c52f7a2e
```
 To acess the tutorial, you need to click the link above, highlight it, right click it and click "Go to https://github.com/user-attachments/assets/..." **[Note: do not acess the link "https://github.com/user-attachments/assets/", it throws you into a 404 page.]**

---
## Features

* **Single-Instance Guard**: Prevents duplicate launcher processes from running simultaneously (`Mutex` on Windows, `flock` on Linux).
* **Dual Auto-Updater**: Checks both `davicamposplayer/flarial-auto-launcher` and `flarialmc/Flarial.Launcher` GitHub Releases on startup to update the launcher script and MSIX/Linux client modules automatically.
* **Quick Presets & Quick Launch (`-Silent` / `--silent`)**:
  * One-click presets (`Competitive PvP`, `Balanced`, `Power Saver`) that configure CPU priority, GPU preference/offload, and system power plans while the game runs (automatically restoring your original power plan on exit).
  * Optional **Quick Launch** mode (`Skip startup dialogs next time`) to launch straight into the game using your saved preferences.
* **Hybrid Launch Automation (Windows) & Native Injection (Linux)**:
  * **Windows**: Locates the UWP package via `Get-StartApps`, waits for the visible WebView2 window, triggers the **Launch** button via Windows UI Automation (with a DPI-aware Win32 mouse fallback), and minimizes the launcher immediately.
  * **Linux**: Launches `io.mrarm.mcpelauncher` (Flatpak) with `LD_PRELOAD` module injection, `gamemoderun`, and `renice` process prioritization.
* **CPU & GPU Focus GUIs**:
  * **CPU Priority**: Choose between `No priority`, `Medium priority`, `High priority`, and `Maximum priority` (`RealTime` / `nice -15`).
  * **GPU Preference**: Configures Windows DirectX `UserGpuPreferences` (`Default`, `Balanced`, `High GPU performance`, `Maximum GPU focus`) for `Minecraft.Windows.exe`, or Linux GPU offload (`DRI_PRIME=1` / NVIDIA Prime Render Offload).
* **In-Game Telemetry HUD (`Alt + Hotkey`)**:
  * Configurable global hotkey (`Alt + M` by default, customizable on startup).
  * Displays live **FPS**, **CPU %**, **GPU %**, and **Server Latency (ms)** (`Local` when in singleplayer).
  * Includes a **Live Settings** panel to adjust CPU/GPU focus and Quick Launch mid-game without restarting.
* **Cross-Region Latency Enhancer**: Monitors active Minecraft UDP server endpoints and prompts to enable `0.5ms` Windows high-resolution timers (`NtSetTimerResolution`) and low-latency TCP socket flags (`TcpAckFrequency` / `TCPNoDelay`)—or elevated socket scheduling on Linux—when connecting to high-ping regions (`>= 95 ms`).
* **DLL Injection Verification & Auto-Close**: Polls `Minecraft.Windows.exe` modules until the Flarial DLL is injected, then closes both the Flarial Launcher and host console automatically.
* **Post-Session Cleanup & Auto-Backup**: Upon closing Minecraft, restores your system power scheme, trims residual background RAM (`EmptyWorkingSet`), clears temporary WebView2/Flatpak cache, backs up Minecraft worlds and Flarial configs (retaining the 3 most recent archives), and displays a session summary.

---

## Repository Structure

### Windows (Root)
* `FlarialAuto.ps1` — **Main automation, GUI, Telemetry HUD, and session management script.**
* `Install.ps1` — Copies the script to `%LOCALAPPDATA%\Flarial` and creates a Desktop shortcut.
* `Extract_Icon.ps1` — Standalone utility to extract the official `.ico` from the installed Flarial MSIX package **(optional, if you want to use a custom icon instead).**
* `Uninstall.ps1` — Removes `%LOCALAPPDATA%\Flarial` and the Desktop shortcut.
* `LICENSE` — **MIT License.**

### Linux (`Linux/`)
* `Linux/flarial-auto.sh` — **Native Bash + Python/Tkinter launcher, `zenity` GUI, Telemetry HUD, and session manager for `io.mrarm.mcpelauncher` (Flatpak).**
* `Linux/install.sh` — Installs the script to `~/.local/share/flarial-auto` and creates `.desktop` shortcuts in the application menu and Desktop.
* `Linux/extract_icon.sh` — Standalone utility to extract the `.png` icon from the `mcpelauncher` Flatpak **(optional, if you want to use a custom icon instead).**
* `Linux/uninstall.sh` — Removes `~/.local/share/flarial-auto` and `.desktop` shortcuts.

---

## Installation

### Windows
1. Clone or download this repository and extract all files into the same folder.
2. *(Optional)* Run `Extract_Icon.ps1` if you want to extract the default Flarial icon, or place your own `flarial.ico` inside `%LOCALAPPDATA%\Flarial`.
3. Right-click `Install.ps1` and select **`Run with PowerShell`** (or run it from a terminal):

```powershell
powershell.exe -ExecutionPolicy Bypass -File ".\Install.ps1"
```

4. Launch **Flarial Auto-Launcher** from your Desktop shortcut.

### Linux (Flatpak `mcpelauncher`)
1. Ensure `flatpak` (with `io.mrarm.mcpelauncher`), `python3` (`python3-tk`), `zenity`, and `curl` are installed.
2. *(Optional)* Run `bash Linux/extract_icon.sh` if you want to extract the default icon, or place your own `flarial.png` inside `~/.local/share/flarial-auto`.
3. Run the installer from a terminal:

```bash
cd Linux && chmod +x *.sh && ./install.sh
```

4. Launch **Flarial Auto-Launcher** from your application menu or Desktop shortcut.

---

## Command-Line Flags

### Windows (`FlarialAuto.ps1`)
You can pass optional switches when running `FlarialAuto.ps1` directly:

* `-SkipUpdate` — **Skips** both GitHub Releases update checks on startup.
* `-NoHighPriority` — **Defaults** CPU priority selection to `No priority` (`Normal`).
* `-Silent` — **Skips startup configuration dialogs** using your saved `config.json`.
* `-Config` — **Forces startup configuration dialogs to appear even when `Quick Launch` is enabled.**

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Flarial\FlarialAuto.ps1" -Silent
```

### Linux (`flarial-auto.sh`)
You can pass optional switches when running `flarial-auto.sh` directly:

* `--skip-update` — **Skips** both GitHub Releases update checks on startup.
* `--silent` — **Skips startup configuration dialogs** using your saved `config.json`.
* `--config` — **Forces startup configuration dialogs to appear even when `Quick Launch` is enabled.**

```bash
bash "\$HOME/.local/share/flarial-auto/flarial-auto.sh" --silent
```

---

## Logs, Config & Backups

**All** `runtime data` is stored in:
* **Windows**: `%LOCALAPPDATA%\Flarial\`
* **Linux**: `~/.local/share/flarial-auto/`

Inside this directory:
* `config.json` — Persists your last selected preset, CPU focus, GPU focus, HUD hotkey, and Quick Launch preference.
* `timings.log` — Records startup telemetry (`LaunchBtnReady`, `ClientInject`, applied priorities, and session summaries).
* `Backups\` — Stores compressed `.zip` (Windows) or `.tar.gz` (Linux) backups of `minecraftWorlds` and Flarial settings (up to 3 rolling backups).
* `mods/` *(Linux)* — Stores the downloaded `libflarial.so` client module.

---

## Requirements

### Windows
* **Windows 10 or Windows 11**
* **Minecraft for Windows** (`Bedrock UWP`)
* **Flarial Launcher** (`MSIX`)
* **`PowerShell 5.1`** or *newer*

### Linux
* **Ubuntu / Debian / Fedora / Arch** (or any distro supporting Flatpak)
* **Minecraft Bedrock Launcher** (`io.mrarm.mcpelauncher` Flatpak)
* **`python3`** (`python3-tk`), **`zenity`**, and **`curl`**

---

## License

**This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.**
