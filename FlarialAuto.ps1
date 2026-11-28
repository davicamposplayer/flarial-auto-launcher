$app = (Get-StartApps | Where-Object { $_.Name -like "*Flarial*" } | Select-Object -First 1).AppID
Start-Process "shell:AppsFolder\$app"

while (-not (Get-Process -Name "*Flarial*" -ErrorAction SilentlyContinue)) {
    Start-Sleep -Milliseconds 300
}
Start-Sleep -Seconds 2

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, int dwExtraInfo);
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
}
"@

$proc = Get-Process -Name "*Flarial*" | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
[Win32]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
$rect = New-Object Win32+RECT
[Win32]::GetWindowRect($proc.MainWindowHandle, [ref]$rect) | Out-Null

$x = [int](($rect.Left + $rect.Right) / 2)
$y = [int](($rect.Top + $rect.Bottom) / 2)

[Win32]::SetCursorPos($x, $y) | Out-Null
Start-Sleep -Milliseconds 150
[Win32]::mouse_event(0x0002, 0, 0, 0, 0)
[Win32]::mouse_event(0x0004, 0, 0, 0, 0)
