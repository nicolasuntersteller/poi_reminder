# build_and_run.ps1 — One-command build & run for poi_reminder on Windows.
#
# Steps:
#   1. Compile the Rust crate (cargo build)
#   2. Copy the DLL to the Flutter build output
#   3. Run `flutter run -d windows`
#
# Usage:
#   .\scripts\build_and_run.ps1                  # Debug
#   .\scripts\build_and_run.ps1 -Release         # Release
#   .\scripts\build_and_run.ps1 -Android         # Build Rust for Android, then flutter run

param(
    [switch]$Release,
    [switch]$Android
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptDir

function Write-Step($msg) { Write-Host "`n========================================" -ForegroundColor Cyan; Write-Host "  $msg" -ForegroundColor Cyan; Write-Host "========================================" -ForegroundColor Cyan }

# --- Step 1: Build Rust ---
Write-Step "Step 1/3 — Building Rust engine"
$rustArgs = @()
if ($Release)  { $rustArgs += "-Release" }
if ($Android)  { $rustArgs += "-Android" }
& "$ScriptDir\build_rust.ps1" @rustArgs

# --- Step 2: Flutter pub get (if needed) ---
Write-Step "Step 2/3 — Resolving Flutter dependencies"
Push-Location $ProjectRoot
flutter pub get
Pop-Location

# --- Step 3: Flutter run ---
Write-Step "Step 3/3 — Launching Flutter app"
$device = if ($Android) { "android" } else { "windows" }
$flutterArgs = @("run", "-d", $device)
if ($Release) { $flutterArgs += "--release" }

Push-Location $ProjectRoot
flutter @flutterArgs
Pop-Location
