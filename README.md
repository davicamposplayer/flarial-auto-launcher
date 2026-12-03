# Flarial Auto-Launcher

[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS-blue)](#requirements) [![Release](https://img.shields.io/github/v/release/davicamposplayer/flarial-auto-launcher?include_prereleases)](https://github.com/davicamposplayer/flarial-auto-launcher/releases) [![Downloads](https://img.shields.io/github/downloads/davicamposplayer/flarial-auto-launcher/total)](https://github.com/davicamposplayer/flarial-auto-launcher/releases) [![License](https://img.shields.io/github/license/davicamposplayer/flarial-auto-launcher)](LICENSE)


* An **automated launcher and performance suite** for **Flarial Client** (Minecraft Bedrock UWP on Windows, Flatpak `mcpelauncher` on Linux, and `Minecraft Bedrock Launcher.app` on macOS). It handles silent startup, dual self/client auto-updates, UI Automation / native module launch triggering, quick performance profiles, CPU/GPU prioritization, high-latency server optimization, an in-game telemetry HUD, and post-session summaries.

---

> [!NOTE]
> This script is **not affiliated with**, endorsed by, or developed with contributions from **Flarial**.

---

> [!TIP]
> **Tutorial — How to install Flarial:**
>
> https://github.com/user-attachments/assets/b82853f3-a4ed-46a4-8349-695355ddd07e



> [!IMPORTANT]
> **Official Minecraft Required:** As shown in the tutorial, **cracked or pirated versions of Minecraft are not supported** by Flarial Client or this launcher.

---
> [!IMPORTANT]
> ## Features
>
> * **Single-Instance Guard**: Prevents duplicate launcher processes from running simultaneously (`Mutex` on Windows, `flock` on Linux, and an atomic lock directory on macOS).
> * **Dual Auto-Updater**: Checks `davicamposplayer/flarial-auto-launcher` and `flarialmc/Flarial.Launcher` GitHub Releases on startup to update both the launcher and client modules automatically.
> * **Quick Presets & Quick Launch (`-Silent` / `--silent`)**:
>   * One-click profiles (`Competitive PvP`, `Balanced`, `Power Saver`) that configure CPU priority, GPU preference/offload, and system power plans—restoring your original plan on exit (or keeping Macs awake via `caffeinate`).
>   * Optional **Quick Launch** mode (`Skip startup dialogs next time`) to boot straight in using your saved preferences.
> * **Platform-Specific Launch & Native Injection**:
>   * **Windows**: Locates the UWP package via `Get-StartApps`, triggers **Launch** via UI Automation (with a DPI-aware Win32 mouse fallback), and minimizes the launcher immediately.
>   * **Linux**: Launches `io.mrarm.mcpelauncher` (Flatpak) with `LD_PRELOAD` injection, `gamemoderun`, and `renice`.
>   * **macOS**: Launches `Minecraft Bedrock Launcher.app` (`mcpelauncher-macos`) with `DYLD_INSERT_LIBRARIES` injection, `caffeinate` anti-sleep protection, and `renice`.
> * **CPU & GPU Focus GUIs**:
>   * **CPU Priority**: `No priority`, `Medium priority`, `High priority`, or `Maximum priority` (`RealTime` / `nice -15`).
>   * **GPU Preference**: Windows DirectX `UserGpuPreferences` (`Default`, `Balanced`, `High GPU performance`, `Maximum GPU focus`), Linux GPU offload (`DRI_PRIME=1` / NVIDIA Prime), or macOS Metal tuning.
> * **In-Game Telemetry HUD (`Alt + Hotkey` / `Option + Hotkey`)**:
>   * Configurable overlay (`Alt + M` / `Option + M` by default) displaying live **FPS**, **CPU %**, **GPU %**, and **Server Latency (ms)** (`Local` in singleplayer), complete with a **Live Settings** panel.
> * **Cross-Region Latency Enhancer**: Detects high-ping UDP server endpoints (`>= 95 ms`) and prompts to enable `0.5ms` Windows timers (`NtSetTimerResolution`) and low-latency TCP flags, or elevated socket scheduling on Linux and macOS.
> * **Module Verification & Auto-Close**: Automatically closes the Flarial Launcher and host console on Windows once the DLL injects, or closes the `mcpelauncher` Qt wrapper once the client spawns on Linux/macOS.
> * **Post-Session Cleanup & Auto-Backup**: Restores power schemes, trims RAM (`EmptyWorkingSet`), clears caches, creates rolling backups of worlds and configs (up to 3 kept), and displays a session summary.

---

## Performance Presets

| Preset | CPU Priority | GPU Preference | System Power / Awake Policy | Best For |
| :--- | :--- | :--- | :--- | :--- |
| **Competitive PvP** | Maximum (`RealTime` / `nice -15`) | Maximum GPU Focus / Prime Offload | High Performance / `caffeinate` | PvP servers, minigames, and maximum FPS. |
| **Balanced** | High / Medium | High GPU Performance / Balanced | Balanced (Restored on exit) | Everyday survival and multiplayer gameplay. |
| **Power Saver** | Default (`No priority`) | Default / Integrated | Power Saver (Restored on exit) | Laptops on battery or low-heat sessions. |

---

## Repository Structure

### Windows (Root)

| File | Description |
| :--- | :--- |
| `FlarialAuto.ps1` | Main automation, GUI, Telemetry HUD, and session management script. |
| `Install.ps1` | Copies the script to `%LOCALAPPDATA%\Flarial` and creates a Desktop shortcut. |
| `Extract_Icon.ps1` | *(Optional)* Extracts the `.ico` file from the Flarial MSIX package. |
| `Uninstall.ps1` | Removes `%LOCALAPPDATA%\Flarial` and the Desktop shortcut. |
| `LICENSE` | MIT License. |

### Linux (`Linux/`)

| File | Description |
| :--- | :--- |
| `Linux/flarial-auto.sh` | Native Bash + Python/Tkinter launcher, `zenity` GUI, Telemetry HUD, and session manager for `io.mrarm.mcpelauncher` (Flatpak). |
| `Linux/install.sh` | Installs files to `~/.local/share/flarial-auto` and creates `.desktop` shortcuts. |
| `Linux/extract_icon.sh` | *(Optional)* Extracts the `.png` icon from the `mcpelauncher` Flatpak. |
| `Linux/uninstall.sh` | Removes `~/.local/share/flarial-auto` and `.desktop` shortcuts. |

### macOS (`macOS/`)

| File | Description |
| :--- | :--- |
| `macOS/macOS_flarial-auto.sh` | Native Bash + AppleScript (`osascript`) + Python/Tkinter launcher, Telemetry HUD, and session manager for `Minecraft Bedrock Launcher.app`. |
| `macOS/macOS_install.sh` | Installs files to `~/Library/Application Support/flarial-auto` and creates `Flarial Auto-Launcher.app` in `~/Applications` and Desktop. |
| `macOS/macOS_extract_icon.sh` | *(Optional)* Extracts the `.icns` icon from `Minecraft Bedrock Launcher.app`. |
| `macOS/macOS_uninstall.sh` | Removes `~/Library/Application Support/flarial-auto`, the `.app` bundle, and the Desktop shortcut. |

---

> [!TIP]
> ## Installation
>
> ### Windows
> 1. Extract all files into the same folder *(optional: run `Extract_Icon.ps1` or place your own `flarial.ico` in `%LOCALAPPDATA%\Flarial`)*.
> 2. Right-click `Install.ps1` and select **Run with PowerShell**, or execute the following in a terminal:
>    ```powershell
>    powershell.exe -ExecutionPolicy Bypass -File ".\Install.ps1"
>    ```
> 3. Launch **Flarial Auto-Launcher** from your Desktop shortcut.
>
> ### Linux (Flatpak `mcpelauncher`)
> 1. Ensure `flatpak` (`io.mrarm.mcpelauncher`), `python3` (`python3-tk`), `zenity`, and `curl` are installed *(optional: run `bash Linux/extract_icon.sh`)*.
> 2. Run the installer:
>    ```bash
>    cd Linux && chmod +x *.sh && ./install.sh
>    ```
>
> ### macOS (`mcpelauncher-macos`)
> 1. Ensure `Minecraft Bedrock Launcher.app` is located in `/Applications` or `~/Applications`, with `python3` (`tkinter`) and `curl` available *(optional: run `bash macOS/macOS_extract_icon.sh`)*.
> 2. Run the installer:
>    ```bash
>    cd macOS && chmod +x *.sh && ./macOS_install.sh
>    ```

---

> [!NOTE]
> ## Command-Line Flags
>
> ### Windows (`FlarialAuto.ps1`)
> * **Supported flags**: `-SkipUpdate`, `-NoHighPriority`, `-Silent`, `-Config`
> ```powershell
> powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Flarial\FlarialAuto.ps1" -Silent
> ```
>
> ### Linux (`flarial-auto.sh`) & macOS (`macOS_flarial-auto.sh`)
> * **Supported flags**: `--skip-update`, `--silent`, `--config`
> ```bash
> # Linux
> bash "\$HOME/.local/share/flarial-auto/flarial-auto.sh" --silent
>
> # macOS
> bash "\$HOME/Library/Application Support/flarial-auto/macOS_flarial-auto.sh" --silent
> ```

---

## Logs, Config & Backups

All runtime data is stored in `%LOCALAPPDATA%\Flarial\` (**Windows**), `~/.local/share/flarial-auto/` (**Linux**), or `~/Library/Application Support/flarial-auto/` (**macOS**):

* `config.json` — Persists presets, CPU/GPU focus settings, HUD hotkey, and Quick Launch preferences.
* `timings.log` — Records startup telemetry (`LaunchBtnReady`, `ClientInject`, applied priorities, and session summaries).
* `Backups/` — Stores compressed `.zip` / `.tar.gz` backups of `minecraftWorlds` and Flarial settings (up to 3 rolling backups).
* `mods/` *(Linux/macOS)* — Stores downloaded `libflarial.so` or `libflarial.dylib` modules.

---

> [!IMPORTANT]
> ## Requirements
>
> | Platform | Prerequisites |
> | :--- | :--- |
> | **Windows** | Windows 10/11, Minecraft for Windows (`Bedrock UWP`), Flarial Launcher (`MSIX`), `PowerShell 5.1+` |
> | **Linux** | Flatpak (`io.mrarm.mcpelauncher`), `python3` (`python3-tk`), `zenity`, `curl` |
> | **macOS** | macOS 12+ (Apple Silicon & Intel), `mcpelauncher-macos`, `python3` (`tkinter`), `curl` |

---

> [!TIP]
> ## Troubleshooting & FAQ
>
> <details>
> <summary><b>Windows Defender or my antivirus flagged the script</b></summary>
>
> Because the launcher automates UI clicks, adjusts process priorities (`RealTime`), and monitors DLL injection into Minecraft, heuristic scanners may occasionally trigger a false positive. All scripts are plain-text and open-source—you can inspect `FlarialAuto.ps1` directly and add `%LOCALAPPDATA%\Flarial` to your exclusions if needed.
> </details>
>
> <details>
> <summary><b>How do I re-open the settings menu if I enabled Quick Launch?</b></summary>
>
> Run your launcher from your terminal using `-Config` (Windows) or `--config` (Linux/macOS) flag, or delete `config.json` inside your runtime data directory to reset your startup preferences.
> </details>
>
> <details>
> <summary><b>The Telemetry HUD isn't showing up in-game</b></summary>
>
> Make sure Minecraft is running in **Borderless Windowed** mode rather than exclusive fullscreen, then press `Alt + M` (Windows/Linux) or `Option + M` (macOS). You can rebind this shortcut inside the HUD's **Live Settings** panel.
> </details>

---

> [!NOTE]
> **License:** This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

