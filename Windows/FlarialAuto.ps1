# ## Parte 1
param(
    [switch]$SkipUpdate,
    [switch]$NoHighPriority,
    [switch]$Config
)

$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\FlarialAutoLauncherMutex", [ref]$createdNew)
if (-not $createdNew) { exit }

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public class Win32 {
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("Kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("Kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, int dwExtraInfo);

    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    public static void ForceForeground(IntPtr hWnd) {
        IntPtr fg = GetForegroundWindow();
        uint pid;
        uint fgThread = GetWindowThreadProcessId(fg, out pid);
        uint appThread = GetCurrentThreadId();
        if (fgThread != appThread) {
            AttachThreadInput(fgThread, appThread, true);
            BringWindowToTop(hWnd);
            ShowWindow(hWnd, 9);
            SetForegroundWindow(hWnd);
            AttachThreadInput(fgThread, appThread, false);
        } else {
            BringWindowToTop(hWnd);
            ShowWindow(hWnd, 9);
            SetForegroundWindow(hWnd);
        }
    }
}
"@

[Win32]::SetProcessDPIAware() | Out-Null

$consolePtr = [Win32]::GetConsoleWindow()
if ($consolePtr -ne [IntPtr]::Zero) {
    [Win32]::ShowWindow($consolePtr, 0) | Out-Null
}

$ErrorActionPreference = "Stop"
$LogDir = "$env:LOCALAPPDATA\Flarial"
$LogFile = "$LogDir\timings.log"
$ConfigFile = "$LogDir\config.json"
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

$cfg = [PSCustomObject]@{
    AutoUpdate   = $true
    HighPriority = $true
}
if (Test-Path $ConfigFile) {
    try {
        $loaded = Get-Content -Path $ConfigFile -Raw | ConvertFrom-Json
        if ($null -ne $loaded.AutoUpdate) { $cfg.AutoUpdate = [bool]$loaded.AutoUpdate }
        if ($null -ne $loaded.HighPriority) { $cfg.HighPriority = [bool]$loaded.HighPriority }
    } catch {}
}
# ## Fim da Parte 1

# ## Parte 2
$runUpdate = -not $SkipUpdate

function Write-TimingLog {
    param([string]$Message)
    $stamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Add-Content -Path $LogFile -Value "[$stamp] $Message" -ErrorAction SilentlyContinue
}

if ($runUpdate) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $installedPkg = Get-AppxPackage -Name "*Flarial*" -ErrorAction SilentlyContinue | Select-Object -First 1
        $release = Invoke-RestMethod -Uri "https://github.com" -Headers @{ "User-Agent" = "FlarialAutoLauncher" } -TimeoutSec 8

        if ($release -and $release.tag_name) {
            $remoteVerStr = ($release.tag_name -replace '^[^0-9]*', '')
            $remoteVer = $null
            $localVer = $null
            [version]::TryParse($remoteVerStr, [ref]$remoteVer) | Out-Null
            if ($installedPkg) {
                [version]::TryParse($installedPkg.Version, [ref]$localVer) | Out-Null
            }

            $needsUpdate = (-not $installedPkg) -or ($remoteVer -and $localVer -and ($remoteVer -gt $localVer))
            if ($needsUpdate) {
                $msixAsset = $release.assets | Where-Object { $_.name -match '\.(msix|msixbundle|appx|appxbundle)$' } | Select-Object -First 1
                if ($msixAsset) {
                    $tempPkg = Join-Path $env:TEMP $msixAsset.name
                    Invoke-WebRequest -Uri $msixAsset.browser_download_url -OutFile $tempPkg -TimeoutSec 60
                    Add-AppxPackage -Path $tempPkg -ForceApplicationShutdown
                    Remove-Item -Path $tempPkg -Force -ErrorAction SilentlyContinue
                    Write-TimingLog "Updated Flarial Launcher to $($release.tag_name)"
                }
            }
        }
    } catch {
        Write-TimingLog "Update check skipped/failed: $($_.Exception.Message)"
    }
}
# ## Fim da Parte 2


# ## Parte 3
$appEntry = Get-StartApps | Where-Object { $_.Name -like "*Flarial*" -and $_.AppID -like "*!*" } | Select-Object -First 1
if (-not $appEntry -or [string]::IsNullOrWhiteSpace($appEntry.AppID)) {
    Write-Warning "Flarial Launcher UWP package was not found."
    exit 1
}

$totalSw = [System.Diagnostics.Stopwatch]::StartNew()
Start-Process "shell:AppsFolder\$($appEntry.AppID)"

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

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
    Start-Sleep -Milliseconds 150
}

if ($targetHandle -eq [IntPtr]::Zero) {
    Write-Warning "Timed out waiting for Flarial Launcher window."
    exit 1
}

[Win32]::ForceForeground($targetHandle)
Start-Sleep -Milliseconds 800

$btnSw = [System.Diagnostics.Stopwatch]::StartNew()
$clickedViaUIA = $false
$btnRect = $null
$btnTimeout = (Get-Date).AddMilliseconds(1800)

$condEn = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::NameProperty,
    "Launch",
    [System.Windows.Automation.PropertyConditionFlags]::IgnoreCase
)
$condPt = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::NameProperty,
    "Iniciar",
    [System.Windows.Automation.PropertyConditionFlags]::IgnoreCase
)
$nameCond = New-Object System.Windows.Automation.OrCondition($condEn, $condPt)
$btnTypeCond = New-Object System.Windows.Automation.PropertyCondition(
    [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
    [System.Windows.Automation.ControlType]::Button
)
$condition = New-Object System.Windows.Automation.AndCondition($btnTypeCond, $nameCond)

$root = $null
try { $root = [System.Windows.Automation.AutomationElement]::FromHandle($targetHandle) } catch {}

while ((Get-Date) -lt $btnTimeout) {
    try {
        if (-not $root) {
            $root = [System.Windows.Automation.AutomationElement]::FromHandle($targetHandle)
        }
        $launchBtn = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $condition)
        if ($launchBtn -and $launchBtn.Current.IsEnabled) {
            try {
                $invokePattern = $launchBtn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
                $invokePattern.Invoke()
                $clickedViaUIA = $true
                break
            } catch {
                $r = $launchBtn.Current.BoundingRectangle
                if ($r.Width -gt 10 -and $r.Height -gt 10) {
                    $btnRect = $r
                    break
                }
            }
        }
    } catch {}
    Start-Sleep -Milliseconds 150
}

$btnSw.Stop()
$btnReadyMs = $btnSw.ElapsedMilliseconds

if (-not $clickedViaUIA) {
    [Win32]::ForceForeground($targetHandle)
    Start-Sleep -Milliseconds 150

    if ($btnRect) {
        $x = [int]($btnRect.Left + ($btnRect.Width / 2))
        $y = [int]($btnRect.Top + ($btnRect.Height / 2))
    } else {
        [Win32]::GetWindowRect($targetHandle, [ref]$rect) | Out-Null
        $x = [int](($rect.Left + $rect.Right) / 2)
        $y = [int](($rect.Top + $rect.Bottom) / 2)
    }

    [Win32]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 80
    [Win32]::mouse_event(0x0002, 0, 0, 0, 0)
    Start-Sleep -Milliseconds 40
    [Win32]::mouse_event(0x0004, 0, 0, 0, 0)
}
# ## Fim da Parte 3

# ## Parte 4
$selectedFocus = "High priority"
if ($NoHighPriority) {
    $selectedFocus = "No priority"
} elseif ($cfg -and $cfg.FocusMode) {
    $selectedFocus = $cfg.FocusMode
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = "Flarial Auto-Launcher - System Focus"
$form.Size = New-Object System.Drawing.Size(340, 235)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.TopMost = $true
$form.BackColor = [System.Drawing.Color]::FromArgb(28, 28, 32)
$form.ForeColor = [System.Drawing.Color]::White

$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = "Select Minecraft CPU focus level:"
$lbl.Location = New-Object System.Drawing.Point(20, 15)
$lbl.Size = New-Object System.Drawing.Size(290, 20)
$form.Controls.Add($lbl)

$options = @("No priority", "Medium priority", "High priority", "Maximum priority")
$radios = @()
$yPos = 42

foreach ($opt in $options) {
    $rb = New-Object System.Windows.Forms.RadioButton
    $rb.Text = $opt
    $rb.Location = New-Object System.Drawing.Point(25, $yPos)
    $rb.Size = New-Object System.Drawing.Size(270, 24)
    $rb.Checked = ($selectedFocus -eq $opt)
    $form.Controls.Add($rb)
    $radios += $rb
    $yPos += 28
}

$btnApply = New-Object System.Windows.Forms.Button
$btnApply.Text = "Apply & Continue"
$btnApply.Location = New-Object System.Drawing.Point(100, 158)
$btnApply.Size = New-Object System.Drawing.Size(130, 32)
$btnApply.BackColor = [System.Drawing.Color]::FromArgb(55, 55, 65)
$btnApply.FlatStyle = "Flat"
$btnApply.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($btnApply)
$form.AcceptButton = $btnApply

$null = $form.ShowDialog()
foreach ($rb in $radios) {
    if ($rb.Checked) { $selectedFocus = $rb.Text; break }
}
$form.Dispose()

try {
    [PSCustomObject]@{ FocusMode = $selectedFocus } | ConvertTo-Json | Set-Content -Path $ConfigFile -Encoding UTF8
} catch {}

$priorityEnum = switch ($selectedFocus) {
    "No priority"      { [System.Diagnostics.ProcessPriorityClass]::Normal }
    "Medium priority"  { [System.Diagnostics.ProcessPriorityClass]::AboveNormal }
    "High priority"    { [System.Diagnostics.ProcessPriorityClass]::High }
    "Maximum priority" { [System.Diagnostics.ProcessPriorityClass]::RealTime }
    default            { [System.Diagnostics.ProcessPriorityClass]::High }
}

$injectSw = [System.Diagnostics.Stopwatch]::StartNew()
$mcTimeout = (Get-Date).AddSeconds(60)
$mcProc = $null
$mcRect = New-Object Win32+RECT

while ((Get-Date) -lt $mcTimeout) {
    $mcCandidates = Get-Process -Name "*Minecraft*" -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }

    foreach ($p in $mcCandidates) {
        if ([Win32]::IsWindowVisible($p.MainWindowHandle)) {
            [Win32]::GetWindowRect($p.MainWindowHandle, [ref]$mcRect) | Out-Null
            if (($mcRect.Right - $mcRect.Left) -gt 400 -and ($mcRect.Bottom - $mcRect.Top) -gt 300) {
                $mcProc = $p
                break
            }
        }
    }

    if ($mcProc) { break }
    Start-Sleep -Milliseconds 150
}

$injected = $false
$injectMs = -1
$priorityApplied = "Normal"

if ($mcProc) {
    $injectTimeout = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $injectTimeout) {
        try {
            $mcProc.Refresh()
            $injected = ($mcProc.Modules | Where-Object { $_.ModuleName -like "*Flarial*" }).Count -gt 0
        } catch {}

        if ($injected) { break }
        Start-Sleep -Milliseconds 150
    }

    $injectSw.Stop()
    $injectMs = $injectSw.ElapsedMilliseconds

    try {
        $mcProc.PriorityClass = $priorityEnum
        $priorityApplied = $mcProc.PriorityClass.ToString()
    } catch {}

    Start-Sleep -Seconds 1

    Get-Process -Name "*Flarial*" -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            if ($_.MainWindowHandle -ne [IntPtr]::Zero) {
                $_.CloseMainWindow() | Out-Null
            }
        } catch {}
    }
    Start-Sleep -Milliseconds 250
    Get-Process -Name "*Flarial*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
} else {
    $injectSw.Stop()
}

$totalSw.Stop()
Write-TimingLog "LaunchBtnReady=${btnReadyMs}ms (UIA=$clickedViaUIA) | ClientInject=${injectMs}ms (Injected=$injected) | Focus=$selectedFocus ($priorityApplied) | Total=${($totalSw.ElapsedMilliseconds)}ms"

if ($mutex) {
    try { $mutex.ReleaseMutex() } catch {}
    $mutex.Dispose()
}

[Environment]::Exit(0)
# ## Fim da Parte 4
