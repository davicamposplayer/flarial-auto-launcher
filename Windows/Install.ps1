# Install.ps1
$ErrorActionPreference = "Stop"

$destDir = "$env:LOCALAPPDATA\Flarial"
New-Item -ItemType Directory -Force -Path $destDir | Out-Null

$scriptSource = Join-Path $PSScriptRoot "FlarialAuto.ps1"
if (-not (Test-Path $scriptSource)) {
    Write-Error "FlarialAuto.ps1 was not found in the same folder as Install.ps1."
    exit 1
}

$destScript = Join-Path $destDir "FlarialAuto.ps1"
Copy-Item -Path $scriptSource -Destination $destScript -Force

$iconHelper = Join-Path $PSScriptRoot "Extract_Icon.ps1"
$icoPath = Join-Path $destDir "flarial.ico"
if ((-not (Test-Path $icoPath)) -and (Test-Path $iconHelper)) {
    try { & $iconHelper } catch {}
}

$desktopDir = [Environment]::GetFolderPath("Desktop")
$shortcutPath = Join-Path $desktopDir "Flarial Auto-Launcher.lnk"

$wsh = New-Object -ComObject WScript.Shell
$sc = $wsh.CreateShortcut($shortcutPath)
$sc.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$destScript`""
$sc.WorkingDirectory = $destDir
$sc.Description = "Launch Flarial Client automatically with performance & telemetry tools"
$sc.WindowStyle = 7

if (Test-Path $icoPath) {
    $sc.IconLocation = "$icoPath,0"
} else {
    $sc.IconLocation = "$env:SystemRoot\System32\SHELL32.dll,13"
}

$sc.Save()
Write-Host "Installed successfully!"
Write-Host "Script location: $destScript"
Write-Host "Shortcut created on Desktop: $shortcutPath"
