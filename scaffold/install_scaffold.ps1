<#
install_scaffold.ps1
Copy scaffold files into a Laravel project and optionally run composer require.

Usage examples:
# Open PowerShell (as needed) and run:
# Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
# .\install_scaffold.ps1 -ProjectPath "E:\Project\Wav to text\ai" -RunComposer
# or without composer: .\install_scaffold.ps1 -ProjectPath "C:\laragon\www\ai"
#>

param(
    [string]$ScaffoldPath = "E:\Project\Wav to text\scaffold",
    [string]$ProjectPath = "E:\Project\Wav to text\ai",
    [switch]$RunComposer
)

function Ensure-Dir($p) {
    if (-not (Test-Path $p)) {
        New-Item -ItemType Directory -Path $p -Force | Out-Null
        Write-Host "Created: $p"
    }
}

# Normalize and check paths
if (-not (Test-Path $ScaffoldPath)) {
    Write-Error "Scaffold path not found: $ScaffoldPath"
    exit 1
}
if (-not (Test-Path $ProjectPath)) {
    Write-Error "Project path not found: $ProjectPath"
    exit 1
}

$ScaffoldPath = (Resolve-Path -Path $ScaffoldPath).ProviderPath
$ProjectPath = (Resolve-Path -Path $ProjectPath).ProviderPath

Write-Host "Scaffold: $ScaffoldPath"
Write-Host "Project:  $ProjectPath"

# 1) Copy TranscriptionController.php
$srcController = Join-Path $ScaffoldPath "TranscriptionController.php"
$destControllerDir = Join-Path $ProjectPath "app\Http\Controllers"
Ensure-Dir $destControllerDir
$destController = Join-Path $destControllerDir "TranscriptionController.php"
if (Test-Path $destController) {
    Copy-Item $destController "$destController.bak" -Force
    Write-Host "Backed up existing controller to $destController.bak"
}
Copy-Item $srcController $destController -Force
Write-Host "Copied controller -> $destController"

# 2) Copy public index
$srcPublic = Join-Path $ScaffoldPath "public_index.html"
$destPublicDir = Join-Path $ProjectPath "public"
Ensure-Dir $destPublicDir
$destPublic = Join-Path $destPublicDir "index.html"
if (Test-Path $destPublic) {
    Copy-Item $destPublic "$destPublic.bak" -Force
    Write-Host "Backed up existing public/index.html to $destPublic.bak"
}
Copy-Item $srcPublic $destPublic -Force
Write-Host "Copied public index -> $destPublic"

# 3) Append route snippet if missing
$srcRoute = Join-Path $ScaffoldPath "routes_api_snippet.txt"
$routesDir = Join-Path $ProjectPath "routes"
Ensure-Dir $routesDir
$apiFile = Join-Path $routesDir "api.php"
if (-not (Test-Path $apiFile)) {
    Set-Content -Path $apiFile -Value '<?php' -Encoding utf8
    Write-Host "Created routes/api.php"
}
$snippet = Get-Content $srcRoute -Raw
$apiContent = Get-Content $apiFile -Raw
if ($apiContent -notmatch "TranscriptionController") {
    Add-Content -Path $apiFile -Value "`n// Added by install_scaffold.ps1`n" -Encoding utf8
    Add-Content -Path $apiFile -Value $snippet -Encoding utf8
    Write-Host "Appended route snippet to $apiFile"
} else {
    Write-Host "Route snippet already present in api.php — skipping."
}

# 4) Copy .env.example (do not overwrite .env)
$srcEnv = Join-Path $ScaffoldPath "env_example.txt"
$destEnvExample = Join-Path $ProjectPath ".env.example"
if (Test-Path $destEnvExample) {
    Copy-Item $destEnvExample "$destEnvExample.bak" -Force
    Write-Host "Backed up existing .env.example to $destEnvExample.bak"
}
Copy-Item $srcEnv $destEnvExample -Force
Write-Host "Copied .env.example -> $destEnvExample (do NOT overwrite .env)"

# 5) Optionally run composer require
if ($RunComposer) {
    Write-Host "RunComposer flag set — checking for composer in PATH..."
    $composer = Get-Command composer -ErrorAction SilentlyContinue
    if ($null -eq $composer) {
        Write-Warning "Composer not found in PATH. Open Laragon terminal and run these commands manually: `ncomposer require google/cloud-speech google/cloud-storage"
    } else {
        Push-Location $ProjectPath
        Write-Host "Running: composer require google/cloud-speech google/cloud-storage"
        & composer require google/cloud-speech google/cloud-storage
        if ($LastExitCode -ne 0) { Write-Warning "composer require failed — check output above." }
        Pop-Location
    }
}

Write-Host "`nFinished. Next steps:"
Write-Host " - Edit your .env (set GOOGLE_APPLICATION_CREDENTIALS, GOOGLE_CLOUD_STORAGE_BUCKET, GOOGLE_SPEECH_LANGUAGE)"
Write-Host " - php artisan config:clear"
Write-Host " - Start server: php artisan serve --host=127.0.0.1 --port=8001"
