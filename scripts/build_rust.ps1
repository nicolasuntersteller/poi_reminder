# build_rust.ps1 — Compile the Rust crate for the current (Windows) platform
# and copy the resulting DLL into the Flutter build output.
#
# Usage:
#   .\build_rust.ps1                  # Debug build
#   .\build_rust.ps1 -Release         # Release build
#   .\build_rust.ps1 -Android         # Cross-compile for Android (all ABIs)

param(
    [switch]$Release,
    [switch]$Android,
    [switch]$Help
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot  # repo root when script is in scripts/
if (-not (Test-Path "$ProjectRoot\rust\Cargo.toml")) {
    $ProjectRoot = $PSScriptRoot  # fallback: script at repo root
}
$RustDir = Join-Path $ProjectRoot "rust"
$BuildRoot = (Resolve-Path (Join-Path $ProjectRoot "..\..\build\poi_reminder") -ErrorAction SilentlyContinue)?.Path
if (-not $BuildRoot) {
    $BuildRoot = [IO.Path]::GetFullPath((Join-Path $ProjectRoot "..\..\build\poi_reminder"))
}

# Ensure cargo is in PATH (default rustup install location)
$cargoDir = Join-Path $env:USERPROFILE ".cargo\bin"
if ((Test-Path $cargoDir) -and ($env:PATH -notlike "*$cargoDir*")) {
    $env:PATH = "$cargoDir;$env:PATH"
}

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

# ---------------------------------------------------------------------------
# Windows (native)
# ---------------------------------------------------------------------------
function Build-Windows {
    Write-Step "Building Rust crate for Windows..."

    $buildArgs = @("build")
    if ($Release) { $buildArgs += "--release" }

    Push-Location $RustDir
    cargo @buildArgs
    if ($LASTEXITCODE -ne 0) { Pop-Location; throw "Cargo build failed." }
    Pop-Location

    $profile = if ($Release) { "release" } else { "debug" }
    # .cargo/config.toml redirects target-dir to $BuildRoot/rust/
    $src = Join-Path $BuildRoot "rust\$profile\poi_reminder_core.dll"

    if (-not (Test-Path $src)) { throw "DLL not found at $src" }

    # Stage the DLL in $BuildRoot/native/windows/ (keeps source dirs clean)
    $nativeDest = Join-Path $BuildRoot "native\windows"
    New-Item -ItemType Directory -Path $nativeDest -Force | Out-Null
    Copy-Item $src $nativeDest -Force
    Write-Host "  Copied DLL -> $nativeDest" -ForegroundColor Green

    # Also ensure it ends up next to the Flutter exe at build time
    $buildBundle = Join-Path $ProjectRoot "build\windows\x64\runner\Debug"
    if ($Release) { $buildBundle = Join-Path $ProjectRoot "build\windows\x64\runner\Release" }
    if (Test-Path (Split-Path $buildBundle)) {
        New-Item -ItemType Directory -Path $buildBundle -Force | Out-Null
        Copy-Item $src $buildBundle -Force
        Write-Host "  Copied DLL -> $buildBundle" -ForegroundColor Green
    }
}

# ---------------------------------------------------------------------------
# Android (cross-compile with cargo-ndk)
# ---------------------------------------------------------------------------
function Build-Android {
    Write-Step "Building Rust crate for Android (via cargo-ndk)..."

    # Ensure cargo-ndk is installed
    if (-not (Get-Command cargo-ndk -ErrorAction SilentlyContinue)) {
        Write-Host "  Installing cargo-ndk..." -ForegroundColor Yellow
        cargo install cargo-ndk
    }

    # Ensure Android NDK targets are installed
    $targets = @(
        "aarch64-linux-android",
        "armv7-linux-androideabi",
        "x86_64-linux-android",
        "i686-linux-android"
    )
    foreach ($t in $targets) {
        rustup target add $t 2>$null
    }

    $buildArgs = @()
    if ($Release) { $buildArgs += "--release" }

    # cargo-ndk outputs .so files into jniLibs (required by Android Gradle plugin)
    $jniLibsDir = Join-Path $ProjectRoot "android\app\src\main\jniLibs"
    Push-Location $RustDir
    cargo ndk -t arm64-v8a -t armeabi-v7a -t x86_64 -t x86 -o $jniLibsDir @buildArgs build
    if ($LASTEXITCODE -ne 0) { Pop-Location; throw "cargo ndk build failed." }
    Pop-Location

    Write-Step "Android .so libraries installed into android/app/src/main/jniLibs/"
    Get-ChildItem -Recurse $jniLibsDir -Filter "*.so" |
        ForEach-Object { Write-Host "  $_" -ForegroundColor Green }
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
if ($Help) {
    Write-Host @"

build_rust.ps1 — Rust build helper for poi_reminder

  -Release    Build in release mode (default: debug)
  -Android    Cross-compile for Android using cargo-ndk
  -Help       Show this message

Examples:
  .\scripts\build_rust.ps1                 # Debug Windows
  .\scripts\build_rust.ps1 -Release        # Release Windows
  .\scripts\build_rust.ps1 -Android        # All Android ABIs
  .\scripts\build_rust.ps1 -Android -Release

"@
    exit 0
}

if ($Android) {
    Build-Android
} else {
    Build-Windows
}

Write-Host "`nRust build complete.`n" -ForegroundColor Green
