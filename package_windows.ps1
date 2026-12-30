# ============================================================================
# BROCALYPSE NOW — Windows x64 Release Packager
# Builds brocalypse_now.exe (-o:speed), stages clean runtime assets (excluding
# heavy .aseprite / reference / macos / unused 1024px masters), and creates
# dist/BrocalypseNow-Windows-x64.zip ready for Steam Depot or website upload.
# ============================================================================
$ErrorActionPreference = "Stop"

$DistDir  = "dist"
$StageDir = Join-Path $DistDir "BrocalypseNow-Windows-x64"
$ZipPath  = Join-Path $DistDir "BrocalypseNow-Windows-x64.zip"

if (Test-Path $StageDir) { Remove-Item -Recurse -Force $StageDir }
if (Test-Path $ZipPath)  { Remove-Item -Force $ZipPath }
New-Item -ItemType Directory -Force -Path $StageDir | Out-Null

Write-Host "[1/4] Building Odin Windows x64 release binary..."
odin build src -o:speed -out:(Join-Path $StageDir "brocalypse_now.exe")
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[2/4] Bundling optional Steamworks Windows runtime..."
$SteamDll = "third_party\steamworks\redistributable_bin\win64\steam_api64.dll"
if (Test-Path $SteamDll) {
    Copy-Item -Force $SteamDll (Join-Path $StageDir "steam_api64.dll")
    if (Test-Path "steam_appid.txt") {
        Copy-Item -Force "steam_appid.txt" (Join-Path $StageDir "steam_appid.txt")
    }
    Write-Host "[STEAM] Bundled steam_api64.dll"
} else {
    Write-Host "[STEAM] steam_api64.dll not present (packaging DRM-free / UDP LAN build)"
}

Write-Host "[3/4] Copying runtime 2K Hi-Bit, Font & Audio assets..."
$DestAssets = Join-Path $StageDir "assets"
robocopy "assets" $DestAssets /E /XD "aseprite_examples" "reference" "macos" "raw" /XF "*.aseprite" "*_1024.png" | Out-Null
# Robocopy exit codes 0-7 indicate success
if ($LASTEXITCODE -gt 7) {
    throw "Robocopy failed with exit code $LASTEXITCODE"
}
$LASTEXITCODE = 0

# Keep the hero 1024 portrait used on Main Menu & Controls screen!
$Hero1024 = "assets\hibit_2k_models\01_rambro_1024.png"
if (Test-Path $Hero1024) {
    Copy-Item -Force $Hero1024 (Join-Path $DestAssets "hibit_2k_models\01_rambro_1024.png")
}

Write-Host "[4/4] Creating $ZipPath..."
Compress-Archive -Path (Join-Path $StageDir "*") -DestinationPath $ZipPath -Force

$ZipSizeMB = [Math]::Round((Get-Item $ZipPath).Length / 1MB, 1)
Write-Host "============================================================================"
Write-Host "[SUCCESS] Windows x64 release ready!"
Write-Host "  Folder : $StageDir"
Write-Host "  ZIP    : $ZipPath ($ZipSizeMB MB)"
Write-Host "============================================================================"
