# Extract_Icon.ps1
Add-Type -AssemblyName System.Drawing
$destDir = "$env:LOCALAPPDATA\Flarial"
New-Item -ItemType Directory -Force -Path $destDir | Out-Null

$pkg = Get-AppxPackage -Name "*Flarial*" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $pkg) { Write-Error "Flarial Launcher package not found."; exit 1 }

$png = Get-ChildItem -Path $pkg.InstallLocation -Recurse -Filter "*.png" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match "Logo|Icon|Square150|Square44" } |
    Sort-Object Length -Descending |
    Select-Object -First 1

if (-not $png) { Write-Error "No icon asset found inside Flarial package."; exit 1 }

$bmp = [System.Drawing.Bitmap]::FromFile($png.FullName)
$resized = New-Object System.Drawing.Bitmap($bmp, 64, 64)
$hIcon = $resized.GetHicon()
$ico = [System.Drawing.Icon]::FromHandle($hIcon)

$icoPath = Join-Path $destDir "flarial.ico"
$fs = [System.IO.File]::OpenWrite($icoPath)
$ico.Save($fs)
$fs.Close()

$ico.Dispose(); $resized.Dispose(); $bmp.Dispose()
Write-Host "Icon extracted successfully to: $icoPath"
