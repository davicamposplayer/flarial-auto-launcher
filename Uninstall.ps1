# Uninstall.ps1
$ErrorActionPreference = "SilentlyContinue"

$destDir = "$env:LOCALAPPDATA\Flarial"
$desktopDir = [Environment]::GetFolderPath("Desktop")
$shortcutPath = Join-Path $desktopDir "Flarial Auto-Launcher.lnk"

Get-Process -Name "powershell" -ErrorAction SilentlyContinue | Where-Object {
    $_.Id -ne $PID -and $_.CommandLine -like "*FlarialAuto.ps1*"
} | Stop-Process -Force

if (Test-Path $shortcutPath) {
    Remove-Item -Path $shortcutPath -Force
    Write-Host "Desktop shortcut removed: $shortcutPath"
}

if (Test-Path $destDir) {
    Remove-Item -Path $destDir -Recurse -Force
    Write-Host "Installation folder removed: $destDir"
}

Write-Host "Flarial Auto-Launcher uninstalled successfully."
