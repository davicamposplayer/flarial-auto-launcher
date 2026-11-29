# Flarial Auto-Launcher

A lightweight PowerShell utility that enables one-click automatic launching for Flarial Launcher v2 (Minecraft Bedrock Edition) on Windows 10 and Windows 11.

Because recent WebView2-based releases of the Flarial Launcher removed native auto-launch functionality and do not accept standard keyboard confirmation events, this script checks for launcher updates, resolves the packaged application ID, dynamically polls the active launcher window state, triggers the **Launch** button once enabled, and closes the launcher cleanly after client injection completes.

## Features

- **Single-Instance & Console Suppression:** Acquires a named system `Mutex` (`Global\FlarialAutoLauncherMutex`) to prevent duplicate executions and hides the host console handle via `ShowWindow` (`user32.dll`).
- **Automated MSIX Update Check:** Queries the official `flarialmc/Flarial.Launcher` GitHub Releases API against the installed package version (`Get-AppxPackage`) and installs newer `.msix`/`.msixbundle` packages silently via `Add-AppxPackage`.
- **Loop-Safe Package Resolution:** Queries installed Windows application packages via `Get-StartApps` and filters strictly for packaged MSIX/UWP AppIDs (`*!*`), preventing recursion loops if a user shortcut contains "Flarial" in its name.
- **Window Handle & Dimension Validation:** Polls active processes using `IsWindowVisible` and `GetWindowRect` to filter out background WebView2 helper processes before dispatching input.
- **Dynamic UI Polling & Hybrid Input Dispatch:** Continuously polls the WebView2 UI Automation tree (`UIAutomationClient`) until the **Launch** button is rendered and enabled (`IsEnabled`), invoking it natively without hijacking the cursor and falling back to verified center-window coordinate input (`user32.dll`) if necessary.
- **Injection Verification & Graceful Cleanup:** Monitors `Minecraft.Windows.exe` for loaded `*Flarial*` modules, waits for the UI input loop to settle, and closes the launcher automatically.
- **Performance Telemetry Log:** Records button readiness latency, DLL injection duration, and total execution time to `%LOCALAPPDATA%\Flarial\timings.log`.
- **Native Execution:** Written entirely in standard PowerShell using built-in Windows assemblies and APIs, requiring no external runtimes or third-party dependencies.

## Prerequisites

- Windows 10 or Windows 11
- Flarial Launcher v2 installed on the system (or internet access on first run to fetch the latest MSIX release automatically)

## Installation and Usage

### 1. Store the Script
Download `FlarialAuto.ps1` from this repository and place it in a permanent local directory using standard ASCII characters (for example, `C:\Flarial\` or `%LOCALAPPDATA%\Flarial\`). Avoid paths containing spaces or accented characters, as Windows shortcut targets can misinterpret non-ASCII paths.

### 2. Create a Desktop Shortcut
1. Right-click on the Desktop and select **New > Shortcut**.
2. Enter the following target command, replacing the path with the full resolved path to your script (do not use environment variables such as `%LOCALAPPDATA%` inside the shortcut target):
   ```text
   powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Path\To\FlarialAuto.ps1"
   ```
3. Click **Next**, assign a name to the shortcut, and select **Finish**.

### 3. Extract the Application Icon (Optional)
To apply the official application icon to the newly created shortcut, run the following snippet in PowerShell to extract and convert the local package asset into an `.ico` file:

```powershell
$dir = "$env:LOCALAPPDATA\Flarial"
New-Item -ItemType Directory -Force -Path $dir | Out-Null

$pkg = (Get-AppxPackage *Flarial*).InstallLocation
$pngPath = (Get-ChildItem $pkg -Recurse -Include *.png | Sort-Object Length -Descending | Select-Object -First 1).FullName

Add-Type -AssemblyName System.Drawing
$bmp = [System.Drawing.Bitmap]::FromFile($pngPath)
$resized = New-Object System.Drawing.Bitmap($bmp, 256, 256)
$icoPath = "$dir\flarial.ico"

$fs = [System.IO.File]::Create($icoPath)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]1)

$ms = New-Object System.IO.MemoryStream
$resized.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
$pngBytes = $ms.ToArray()

$bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0)
$bw.Write([uint16]1); $bw.Write([uint16]32)
$bw.Write([uint32]$pngBytes.Length); $bw.Write([uint32]22)
$bw.Write($pngBytes)

$bw.Close(); $fs.Close(); $ms.Dispose(); $bmp.Dispose(); $resized.Dispose()
```

Open the shortcut **Properties**, select **Change Icon...**, and browse to `%LOCALAPPDATA%\Flarial\flarial.ico`.

## Configuration and Diagnostics

### Skipping the Startup Update Check
To bypass the GitHub Releases version check for offline use or faster launches, append `-SkipUpdate` to the shortcut target:

```text
powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Path\To\FlarialAuto.ps1" -SkipUpdate
```

### Viewing Timing Metrics
After each execution, the utility appends timing metrics to `%LOCALAPPDATA%\Flarial\timings.log`:

```text
[2026-11-29 12:00:00] LaunchBtnReady=1140ms (UIA=True) | ClientInject=3420ms (Injected=True) | Total=5890ms
```

- `LaunchBtnReady`: Elapsed time from launcher startup until the **Launch** button became interactive.
- `ClientInject`: Elapsed time from launcher invocation until the Flarial client DLL was detected inside `Minecraft.Windows.exe`.

## Disclaimer

This is an unofficial community utility and is not affiliated with, endorsed by, or maintained by the Flarial Client development team. No proprietary binaries, executables, or client DLLs are distributed in this repository.
