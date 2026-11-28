# Flarial Auto-Launcher

A lightweight PowerShell utility that enables one-click automatic launching for Flarial Launcher v2 (Minecraft Bedrock Edition) on Windows 10 and Windows 11.

Because recent WebView2-based releases of the Flarial Launcher removed native auto-launch functionality and do not accept standard keyboard confirmation events, this script resolves the packaged application ID, monitors the launcher window state, and dispatches a targeted input event to the **Launch** button once initialized.

## Features

- **Dynamic Package Resolution:** Queries installed Windows application packages via `Get-StartApps`, ensuring compatibility across launcher updates without hardcoded directory paths.
- **Coordinate-Based Interaction:** Calculates the center coordinates of the active launcher window (`GetWindowRect`) to reliably trigger the launch sequence.
- **Native Execution:** Written entirely in standard PowerShell using Windows API (`user32.dll`) calls, requiring no external runtimes or third-party dependencies.

## Prerequisites

- Windows 10 or Windows 11
- Flarial Launcher v2 installed on the system

## Installation and Usage

### 1. Store the Script
Download `FlarialAuto.ps1` from this repository and place it in a permanent local directory (for example, `%LOCALAPPDATA%\Flarial\`).

### 2. Create a Desktop Shortcut
1. Right-click on the Desktop and select **New > Shortcut**.
2. Enter the following target command, replacing the path with the actual location of your script:
   ```text
   powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File "C:\Path\To\FlarialAuto.ps1"
   ```
3. Click **Next**, assign a name to the shortcut, and select **Finish**.

### 3. Extract the Application Icon (Optional)
To apply the official application icon to the newly created shortcut, run the following snippet in PowerShell to extract and convert the local package asset into an `.ico` file:

```powershell
\$pkg = (Get-AppxPackage *Flarial*).InstallLocation
pngPath = (Get-ChildItem "pkg" -Recurse -Include *.png | Sort-Object Length -Descending | Select-Object -First 1).FullName
Add-Type -AssemblyName System.Drawing
\(bmp = [System.Drawing.Bitmap]::FromFile(\)pngPath)
resized = New-Object System.Drawing.Bitmap(bmp, 256, 256)
icoPath = "env:LOCALAPPDATA\Flarial\flarial.ico"
\(fs = [System.IO.File]::Create(\)icoPath)
bw = New-Object System.IO.BinaryWriter(fs)
\(bw.Write([uint16]0);\)bw.Write([uint16]1); \(bw.Write([uint16]1)\)ms = New-Object System.IO.MemoryStream
\$resized.Save(\(ms, [System.Drawing.Imaging.ImageFormat]::Png)\)pngBytes = \(ms.ToArray()\)bw.Write([byte]0); \(bw.Write([byte]0);\)bw.Write([byte]0); \(bw.Write([byte]0)\)bw.Write([uint16]1); \(bw.Write([uint16]32)\)bw.Write([uint32]pngBytes.Length); bw.Write([uint32]22)
bw.Write(pngBytes)
bw.Close(); fs.Close(); bmp.Dispose(); resized.Dispose()
```

Open the shortcut **Properties**, select **Change Icon...**, and browse to `%LOCALAPPDATA%\Flarial\flarial.ico`.

## Configuration

If the script triggers the click event before the launcher finishes initializing (`Ready!` status), open `FlarialAuto.ps1` in a text editor and increase the delay value:

```powershell
Start-Sleep -Seconds 2
```

Adjust the integer value to `3` or `4` depending on system startup performance.

## Disclaimer

This is an unofficial community utility and is not affiliated with, endorsed by, or maintained by the Flarial Client development team. No proprietary binaries, executables, or client DLLs are distributed in this repository.

