# ============================================================================
# BROCALYPSE NOW — Game Assets Fetcher (Windows PowerShell)
# Downloads the binary asset pack from GitHub Releases and verifies SHA-256.
# ============================================================================
$ErrorActionPreference = "Stop"

$AssetTag       = if ($env:ASSET_TAG) { $env:ASSET_TAG } else { "v1.0.0" }
$AssetFile      = "brocalypse-assets-v1.0.0.tar.gz"
$AssetUrl       = if ($env:ASSET_URL) { $env:ASSET_URL } else { "https://github.com/M1XXRON/brocalypse-now/releases/download/$AssetTag/$AssetFile" }
$ExpectedSha256 = "89b48abce13291bd83df774a2b64d4676dbc91388c21de7458fbe1d61a33ffc4"

$RootDir    = if ($env:TARGET_DIR) { $env:TARGET_DIR } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$BuildDir   = Join-Path $RootDir "build"
$TmpArchive = Join-Path $BuildDir $AssetFile

$Sentinel1 = Join-Path $RootDir "assets\audio\music\music_menu.wav"
$Sentinel2 = Join-Path $RootDir "assets\hibit_2k_models\01_rambro_1024.png"
if ((Test-Path $Sentinel1) -and (Test-Path $Sentinel2) -and ($env:FORCE_FETCH -ne "1")) {
    Write-Host "[ASSETS] Game assets already present in $RootDir\assets (set FORCE_FETCH=1 to re-download)."
    exit 0
}

New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null
Write-Host "[ASSETS] Downloading $AssetFile from $AssetUrl..."
Invoke-WebRequest -Uri $AssetUrl -OutFile $TmpArchive

Write-Host "[ASSETS] Verifying SHA-256 checksum..."
$ActualSha256 = (Get-FileHash -Path $TmpArchive -Algorithm SHA256).Hash.ToLowerInvariant()
if ($ActualSha256 -ne $ExpectedSha256) {
    Remove-Item -Force $TmpArchive -ErrorAction SilentlyContinue
    throw "SHA-256 mismatch! Expected $ExpectedSha256, got $ActualSha256"
}

Write-Host "[ASSETS] Extracting into $RootDir\assets\..."
tar -xzf $TmpArchive -C $RootDir
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Remove-Item -Force $TmpArchive -ErrorAction SilentlyContinue
Write-Host "[ASSETS] Ready!"
