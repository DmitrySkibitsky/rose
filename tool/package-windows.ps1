# Packs an app's release bundle as a Windows installer (docs/development.md#windows).
#
#   tool/package-windows.ps1 <app>    writes build/dist/<app>-<version>-windows-x64.exe and its
#                                     SHA-256, from the bundle of `flutter build windows`
param([Parameter(Mandatory)][string]$App)

$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)

$pubspec = Get-Content "apps/$App/pubspec.yaml" -Raw
if ($pubspec -notmatch '(?m)^version: *(([0-9.]+)[^+\s]*)\+([0-9]+)') { throw "no version in apps/$App/pubspec.yaml" }
$version = $Matches[1]
# The build number grows with every release, alphas included, which the first three do not.
$numeric = "$($Matches[2]).$($Matches[3])"
$bundle = Resolve-Path "apps/$App/build/windows/x64/runner/Release"
$name = "$App-$version-windows-x64"
New-Item -ItemType Directory -Force build/dist | Out-Null
$out = Resolve-Path build/dist

$iscc = (Get-Command iscc -ErrorAction SilentlyContinue)?.Source
if (-not $iscc) { $iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" }
& $iscc /Qp "/DVersion=$version" "/DNumericVersion=$numeric" "/DBundle=$bundle" `
  "/DOutDir=$out" "/DOutName=$name" "apps/$App/windows/packaging/$App.iss"
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed: $LASTEXITCODE" }

$hash = (Get-FileHash "$out/$name.exe" -Algorithm SHA256).Hash.ToLower()
"$hash  $name.exe" | Set-Content -NoNewline "$out/$name.exe.sha256"
Write-Output "$out/$name.exe"
