# scripts/test_part2_ngrok_config.ps1
# Part 2 automated test: verifies ngrok binary is present and auth token is configured.
#
# What it checks:
#   - ngrok.exe found in build\ or PATH
#   - ngrok version is readable
#   - ngrok config file exists with authtoken set
#   - ngrok config check passes
#
# Usage:
#   powershell -ExecutionPolicy Bypass -NonInteractive -File scripts\test_part2_ngrok_config.ps1

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$pass = 0
$fail = 0

function Pass { param($msg) Write-Host "  [PASS] $msg" -ForegroundColor Green; $script:pass++ }
function Fail { param($msg) Write-Host "  [FAIL] $msg" -ForegroundColor Red;   $script:fail++ }

Write-Host ""
Write-Host "=== Part 2: ngrok configuration test ===" -ForegroundColor Cyan
Write-Host ""

# ------------------------------------------------------------------
# Test A: ngrok binary found
# ------------------------------------------------------------------
Write-Host "-- Binary --"
$ngrokExe = "$ProjectRoot\build\ngrok.exe"
if (Test-Path $ngrokExe) {
    Pass "ngrok.exe found at build\ngrok.exe"
} elseif (Get-Command ngrok -ErrorAction SilentlyContinue) {
    $ngrokExe = (Get-Command ngrok).Source
    Pass "ngrok found in PATH: $ngrokExe"
} else {
    Fail "ngrok.exe not found in build\ or PATH"
    Write-Host ""
    Write-Host "  Run the download step first (ngrok.exe should be in build\)." -ForegroundColor DarkGray
    exit 1
}

# ------------------------------------------------------------------
# Test B: version is readable
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Version --"
try {
    $version = & $ngrokExe version 2>&1
    Pass "ngrok reports version: $version"
} catch {
    Fail "Could not run 'ngrok version': $($_.Exception.Message)"
}

# ------------------------------------------------------------------
# Test C: config file exists and contains authtoken
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Auth token --"
$configCandidates = @(
    "$env:LOCALAPPDATA\ngrok\ngrok.yml",
    "$env:USERPROFILE\AppData\Local\ngrok\ngrok.yml",
    "$env:USERPROFILE\.ngrok2\ngrok.yml"
)
$configFile = $configCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($configFile) {
    Pass "Config file found: $configFile"
    $content = Get-Content $configFile -Raw
    if ($content -match "authtoken\s*:") {
        Pass "authtoken is present in config"
    } else {
        Fail "authtoken not set - run: build\ngrok.exe config add-authtoken <your-token>"
    }
} else {
    Fail "ngrok config file not found - run: build\ngrok.exe config add-authtoken <your-token>"
}

# ------------------------------------------------------------------
# Test D: ngrok config check passes
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Config syntax check --"
try {
    $output = & $ngrokExe config check 2>&1
    if ($LASTEXITCODE -eq 0) {
        Pass "ngrok config check passed"
    } else {
        Fail "ngrok config check failed: $output"
    }
} catch {
    Fail "Could not run 'ngrok config check': $($_.Exception.Message)"
}

# ------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------
Write-Host ""
Write-Host "=======================================" -ForegroundColor Cyan
Write-Host "  Passed: $pass" -ForegroundColor Green
if ($fail -gt 0) {
    Write-Host "  Failed: $fail" -ForegroundColor Red
} else {
    Write-Host "  Failed: $fail"
}
Write-Host "=======================================" -ForegroundColor Cyan

exit $(if ($fail -eq 0) { 0 } else { 1 })
