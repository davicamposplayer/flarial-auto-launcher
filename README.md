# Flarial Auto-Launcher

• An **automated** PowerShell launcher and **performance** suite for **Flarial Client** (Minecraft Bedrock UWP). It handles **silent startup**, **dual self/MSIX auto-updates**, **UI Automation / Win32 launch triggering**, **quick performance profiles**, **CPU/GPU prioritization**, **high-latency server optimization**, an **in-game telemetry HUD**, and an **summary** after Mineraft closes.

---

## Features

* **Single-Instance Guard (`Mutex`)**: Prevents duplicate launcher processes from running simultaneously.
* **Dual Auto-Updater**: Checks both `davicamposplayer/flarial-auto-launcher` and `flarialmc/Flarial.Launcher` GitHub Releases on startup to update the launcher script and MSIX client automatically.
* **Quick Presets & Quick Launch (`-Silent`)**:
  * One-click presets (`Competitive PvP`, `Balanced`, `Power Saver`) that configure CPU priority, GPU preference, and Windows power plans while the game runs (automatically restoring your original power plan on exit).
  * Optional **Quick Launch** mode (`Skip startup dialogs next time`) to launch straight into the game using your saved preferences.
* **Hybrid Launch Automation**: Locates the UWP package via `Get-StartApps`, waits for the visible WebView2 window, triggers the **Launch** button via Windows UI Automation (with a DPI-aware Win32 mouse fallback), and minimizes the launcher immediately.
* **CPU & GPU Focus GUIs**:
  * **CPU Priority**: Choose between `No priority`, `Medium priority`, `High priority`, and `Maximum priority` (`RealTime`).
  * **GPU Preference**: Configures Windows DirectX `UserGpuPreferences` (`Default`, `Balanced`, `High GPU performance`, `Maximum GPU focus`) for `Minecraft.Windows.exe`.
* **In-Game Telemetry HUD (`Alt + Hotkey`)**:
  * Configurable global hotkey (`Alt + M` by default, customizable on startup).
  * Displays live **FPS**, **CPU %**, **GPU %**, and **Server Latency (ms)** (`Local` when in singleplayer).
  * Includes a **Live Settings** panel to adjust CPU/GPU focus and Quick Launch mid-game without restarting.
* **Cross-Region Latency Enhancer**: Monitors active Minecraft UDP server endpoints and prompts to enable `0.5ms` Windows high-resolution timers (`NtSetTimerResolution`) and low-latency TCP socket flags (`TcpAckFrequency` / `TCPNoDelay`) when connecting to high-ping regions (`>= 95 ms`).
* **DLL Injection Verification & Auto-Close**: Polls `Minecraft.Windows.exe` modules until the Flarial DLL is injected, then closes both the Flarial Launcher and host console automatically.
* **Post-Session Cleanup & Auto-Backup**: Upon closing Minecraft, restores your Windows power scheme, trims residual background RAM (`EmptyWorkingSet`), clears temporary WebView2 cache, backs up Minecraft worlds and Flarial configs (retaining the 3 most recent archives), and displays a session summary.

---

## Repository Structure

* `FlarialAuto.ps1` — **Main automation, GUI, Telemetry HUD, and session management script.**
* `Install.ps1` — Copies the script to `%LOCALAPPDATA%\Flarial` and creates a Desktop shortcut.
* `Extract_Icon.ps1` — Standalone utility to extract the official `.ico` from the installed Flarial MSIX package **(optional, if you want to use a custom icon instead).**
* `Uninstall.ps1` — Removes `%LOCALAPPDATA%\Flarial` and the Desktop shortcut.
* `LICENSE` — **MIT License.**

---

## Installation

1. Clone or download this repository and extract all files into the same folder.
2. *(Optional)* Run `Extract_Icon.ps1` if you want to extract the default Flarial icon, or place your own `flarial.ico` inside `%LOCALAPPDATA%\Flarial`.
3. Right-click `Install.ps1` and select **`Run with PowerShell`** (or run it from a terminal):

```powershell
powershell.exe -ExecutionPolicy Bypass -File ".\Install.ps1"
```

4. Launch **Flarial Auto-Launcher** from your Desktop shortcut.

---

## Command-Line Flags

You can pass optional switches when running `FlarialAuto.ps1` directly:

* `-SkipUpdate` — **Skips** both GitHub Releases update checks on startup.
* `-NoHighPriority` — **Defaults** CPU priority selection to `No priority` (`Normal`).
* `-Silent` — **Skips startup configuration dialogs** using your saved `config.json`.
* `-Config` — **Forces startup configuration dialogs to appear even when `Quick Launch` is enabled.**

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Flarial\FlarialAuto.ps1" -Silent
```

---

## Logs, Config & Backups

**All** `runtime data` is stored in `%LOCALAPPDATA%\Flarial\`:

* `config.json` — Persists your last selected preset, CPU focus, GPU focus, HUD hotkey, and Quick Launch preference.
* `timings.log` — Records startup telemetry (`LaunchBtnReady`, `ClientInject`, applied priorities, and session summaries).
* `Backups\` — Stores compressed `.zip` backups of `minecraftWorlds` and Flarial settings (up to 3 rolling backups).

---

## Requirements

* **Windows 10 or Windows 11**
* **Minecraft for Windows** (`Bedrock UWP`)
* **Flarial Launcher** (`MSIX`)
* **`PowerShell 5.1`** or *newer*

---

## License

**This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.**
