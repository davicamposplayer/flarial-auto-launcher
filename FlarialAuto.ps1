$ErrorActionPreference = "Stop"

# 1. Resolve ONLY the real packaged Flarial app (ignores desktop .lnk shortcuts that contain "Flarial")
$appEntry = Get-StartApps | Where-Object { $_.Name -like "*Flarial*" -and $_.AppID -like "*!*" } | Select-Object -First 1
if (-not $appEntry -or [string]::IsNullOrWhiteSpace($appEntry.AppID)) {
    Write-Warning "Flarial Launcher UWP package was not found."
    exit 1
}

Start-Process "shell:AppsFolder\$($appEntry.AppID)"

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public class Win32 {
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, int dwExtraInfo);

    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }
}
"@

# 2. Wait for the actual visible launcher window (ignores background WebView2 helper processes)
$targetHandle = [IntPtr]::Zero
$rect = New-Object Win32+RECT
$timeout = (Get-Date).AddSeconds(20)

while ((Get-Date) -lt $timeout) {
    $candidates = Get-Process -Name "*Flarial*" -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }

    foreach ($p in $candidates) {
        if ([Win32]::IsWindowVisible($p.MainWindowHandle)) {
            [Win32]::GetWindowRect($p.MainWindowHandle, [ref]$rect) | Out-Null
            $width = $rect.Right - $rect.Left
            $height = $rect.Bottom - $rect.Top

            if ($width -gt 200 -and $height -gt 200) {
                $targetHandle = $p.MainWindowHandle
                break
            }
        }
    }

    if ($targetHandle -ne [IntPtr]::Zero) { break }
    Start-Sleep -Milliseconds 250
}

if ($targetHandle -eq [IntPtr]::Zero) {
    Write-Warning "Timed out waiting for Flarial Launcher window."
    exit 1
}

# Give WebView2 time to finish loading the page DOM after the window frame appears
Start-Sleep -Milliseconds 1500

# 3. Try native UI Automation click on the "Launch" button first
$clickedViaUIA = $false
try {
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($targetHandle)
    $condition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::NameProperty,
        "Launch",
        [System.Windows.Automation.PropertyConditionFlags]::IgnoreCase
    )
    $launchBtn = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)

    if ($launchBtn) {
        $invokePattern = $launchBtn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
        $invokePattern.Invoke()
        $clickedViaUIA = $true
    }
} catch {
}

# 4. Safe coordinate fallback if UI Automation couldn't find the button
if (-not $clickedViaUIA) {
    [Win32]::ShowWindow($targetHandle, 9) | Out-Null
    [Win32]::SetForegroundWindow($targetHandle) | Out-Null
    Start-Sleep -Milliseconds 200

    [Win32]::GetWindowRect($targetHandle, [ref]$rect) | Out-Null
    $x = [int](($rect.Left + $rect.Right) / 2)
    $y = [int](($rect.Top + $rect.Bottom) / 2)

    [Win32]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 100
    [Win32]::mouse_event(0x0002, 0, 0, 0, 0)
    Start-Sleep -Milliseconds 50
    [Win32]::mouse_event(0x0004, 0, 0, 0, 0)
}

# 5. Wait for Minecraft Bedrock to start, let Flarial finish injecting, then close the launcher
$mcTimeout = (Get-Date).AddSeconds(30)
$mcStarted = $false

while ((Get-Date) -lt $mcTimeout) {
    if (Get-Process -Name "Minecraft.Windows" -ErrorAction SilentlyContinue) {
        $mcStarted = $true
        break
    }
    Start-Sleep -Milliseconds 500
}

if ($mcStarted) {
    # Wait 3 seconds so DLL injection completes cleanly before closing the launcher
    Start-Sleep -Seconds 3
    Get-Process -Name "*Flarial*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
