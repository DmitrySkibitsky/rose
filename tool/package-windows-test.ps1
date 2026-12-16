# Installs the installer of tool/package-windows.ps1, then checks on the real window what
# rose_shell's Windows plugin does (docs/development.md#windows): the window is shown, keeps its
# place and maximized state between starts, and has a smallest size. Then updates the running
# app as the app updates itself (docs/architecture/006-app-family.md#updates).
#
#   tool/package-windows-test.ps1 <app> <installer> <screenshot directory>
param(
  [Parameter(Mandatory)][string]$App,
  [Parameter(Mandatory)][string]$Installer,
  [Parameter(Mandatory)][string]$Screenshots
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Win {
  [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr w, out Rect r);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr w, int x, int y, int cx, int cy, bool paint);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr w, int command);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr w);
}
'@
New-Item -ItemType Directory -Force $Screenshots | Out-Null
$target = Join-Path $env:RUNNER_TEMP "installed-$App"

function Check([string]$what, [bool]$ok, $seen) {
  if (-not $ok) { throw "FAILED: $what (got: $seen)" }
  Write-Output "ok: $what"
}

function Start-App {
  $process = Start-Process "$target\$App.exe" -PassThru
  foreach ($i in 1..120) {
    $process.Refresh()
    if ($process.HasExited) { throw "$App ended at once: $($process.ExitCode)" }
    # Only a window already shown: the runner shows it with the first frame.
    if ($process.MainWindowHandle -ne 0) { Start-Sleep 2; return $process }
    Start-Sleep -Milliseconds 500
  }
  throw "$App shows no window"
}

function Stop-App($process) {
  # As the user closes it; the app saves the last changes first.
  $process.CloseMainWindow() | Out-Null
  if (-not $process.WaitForExit(15000)) { $process.Kill(); throw "$App does not close" }
}

function Get-Place($process) {
  $rect = New-Object Win+Rect
  [Win]::GetWindowRect($process.MainWindowHandle, [ref]$rect) | Out-Null
  "$($rect.Left),$($rect.Top) $($rect.Right - $rect.Left)x$($rect.Bottom - $rect.Top)"
}

function Save-Screen([string]$name) {
  $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $image = New-Object System.Drawing.Bitmap $bounds.Width, $bounds.Height
  [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
  $image.Save((Join-Path $Screenshots "$name.png"))
}

$setup = Start-Process $Installer "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR=`"$target`"" -Wait -PassThru
Check 'the installer succeeds' ($setup.ExitCode -eq 0) $setup.ExitCode

$process = Start-App
Save-Screen 'first-start'
# Wider than every app's smallest window (AppSpec.minimumWindowSize, rosebase's 920).
[Win]::MoveWindow($process.MainWindowHandle, 60, 40, 960, 600, $true) | Out-Null
Start-Sleep 1
$place = Get-Place $process
Check 'the window moves' ($place -eq '60,40 960x600') $place
Stop-App $process

$process = Start-App
$seen = Get-Place $process
Check 'the window opens where it was closed' ($seen -eq $place) $seen
Save-Screen 'second-start'
[Win]::MoveWindow($process.MainWindowHandle, 60, 40, 100, 100, $true) | Out-Null
$seen = Get-Place $process
Check 'the window has a smallest size' ($seen -match ' (\d+)x(\d+)$' -and [int]$Matches[1] -ge 360 -and [int]$Matches[2] -ge 320) $seen
[Win]::MoveWindow($process.MainWindowHandle, 60, 40, 960, 600, $true) | Out-Null
[Win]::ShowWindow($process.MainWindowHandle, 3) | Out-Null
Start-Sleep 1
Stop-App $process

$process = Start-App
Check 'the window opens maximized again' ([Win]::IsZoomed($process.MainWindowHandle)) (Get-Place $process)
Save-Screen 'maximized'
[Win]::ShowWindow($process.MainWindowHandle, 9) | Out-Null
Start-Sleep 1
$seen = Get-Place $process
Check 'restored, it has the size it had before' ($seen -eq $place) $seen
Stop-App $process

# The app starts the installer with its process id and closes: the installer waits for it, puts
# the files in the folder it was installed in, and starts it again.
$process = Start-App
$marker = "$target\data\update-marker"
Set-Content $marker 'old'
$setup = Start-Process $Installer "/SILENT /SUPPRESSMSGBOXES /NORESTART /WAITPID=$($process.Id)" -PassThru
# Without it, PowerShell forgets the exit code of a process it did not wait for.
$null = $setup.Handle
# Longer than the installation takes, so that an installer that did not wait would have ended.
Start-Sleep 20
Check 'the update waits for the app' (-not $setup.HasExited -and (Test-Path $marker)) $setup.HasExited
Stop-App $process
if (-not $setup.WaitForExit(180000)) { $setup.Kill(); throw 'the update does not end' }
Check 'the update succeeds' ($setup.ExitCode -eq 0) $setup.ExitCode
Check 'the update replaced the installed files' (-not (Test-Path $marker)) $marker
$restarted = $null
foreach ($i in 1..120) {
  $restarted = Get-Process $App -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -eq "$target\$App.exe" -and $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if ($restarted) { break }
  Start-Sleep -Milliseconds 500
}
Check 'the update starts the app again' ($null -ne $restarted) $target
Start-Sleep 2
Save-Screen 'updated'
Stop-App $restarted

$uninstall = Start-Process "$target\unins000.exe" '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait -PassThru
Check 'the uninstaller succeeds' ($uninstall.ExitCode -eq 0) $uninstall.ExitCode
# The uninstaller deletes itself last, after its process has answered.
foreach ($i in 1..20) { if (-not (Test-Path "$target\$App.exe")) { break }; Start-Sleep -Milliseconds 500 }
Check 'the app is gone' (-not (Test-Path "$target\$App.exe")) $target
