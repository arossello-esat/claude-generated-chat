# scripts/test_part3_tunnel.ps1
# Parts 3+4 automated test: starts server and ngrok, then asserts the full tunnel flow.
#
# What it checks:
#   Part 3 (start_ngrok.ps1 flow):
#     - Server starts and serves HTTP 200 from the correct working directory
#     - ngrok starts and reports a public HTTPS URL via its local API
#   Part 4 (healthcheck assertions):
#     - Local server: GET http://localhost:8080  -> HTTP 200
#     - ngrok API:    GET http://localhost:4040/api/tunnels -> HTTPS tunnel present
#     - Public URL:   GET <tunnel-url>           -> HTTP 200 (with skip-browser-warning header)
#
# Requires: Part 1 and Part 2 tests to have passed first.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -NonInteractive -File scripts\test_part3_tunnel.ps1

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$pass = 0
$fail = 0
$serverProc = $null
$ngrokProc  = $null

function Pass { param($msg) Write-Host "  [PASS] $msg" -ForegroundColor Green; $script:pass++ }
function Fail { param($msg) Write-Host "  [FAIL] $msg" -ForegroundColor Red;   $script:fail++ }

function Stop-All {
    if ($script:ngrokProc  -and -not $script:ngrokProc.HasExited)  { $script:ngrokProc.Kill();  $script:ngrokProc.WaitForExit(3000)  | Out-Null }
    if ($script:serverProc -and -not $script:serverProc.HasExited) { $script:serverProc.Kill(); $script:serverProc.WaitForExit(3000) | Out-Null }
}

trap { Stop-All; break }

Write-Host ""
Write-Host "=== Parts 3+4: tunnel flow test ===" -ForegroundColor Cyan
Write-Host ""

# ------------------------------------------------------------------
# Setup: resolve executables
# ------------------------------------------------------------------
Write-Host "-- Setup --"

$exe = "$ProjectRoot\build\Debug\chat_server.exe"
if (-not (Test-Path $exe)) { $exe = "$ProjectRoot\build\Release\chat_server.exe" }
if (-not (Test-Path $exe)) {
    Write-Host "[ERROR] chat_server.exe not found. Run scripts\build.bat first." -ForegroundColor Red
    exit 1
}
Write-Host "  Server  : $exe"

$ngrokExe = "$ProjectRoot\build\ngrok.exe"
if (-not (Test-Path $ngrokExe)) {
    if (Get-Command ngrok -ErrorAction SilentlyContinue) { $ngrokExe = "ngrok" }
    else {
        Write-Host "[ERROR] ngrok.exe not found. Run Part 2 setup first." -ForegroundColor Red
        exit 1
    }
}
Write-Host "  ngrok   : $ngrokExe"

$portInUse = (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue)
if ($portInUse) {
    Write-Host "[ERROR] Port 8080 is already in use. Stop any running server first." -ForegroundColor Red
    exit 1
}

# ------------------------------------------------------------------
# Step 1: Start server from build\ and wait for it
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Part 3a: start server --"
$buildDir = Split-Path (Split-Path $exe)
$serverProc = Start-Process -FilePath $exe -WorkingDirectory $buildDir -PassThru
Write-Host "  PID: $($serverProc.Id)" -NoNewline

$serverReady = $false
for ($i = 0; $i -lt 15; $i++) {
    Start-Sleep -Seconds 1
    Write-Host "." -NoNewline
    try {
        $null = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
        $serverReady = $true; break
    } catch {
        if ($_.Exception.Response) { $serverReady = $true; break }
    }
}
Write-Host ""

if ($serverReady) { Pass "Server started and is listening on :8080" }
else              { Fail "Server did not become ready in time"; Stop-All; exit 1 }

# ------------------------------------------------------------------
# Step 2: Start ngrok and wait for tunnel URL
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Part 3b: start ngrok tunnel --"
$ngrokProc = Start-Process -FilePath $ngrokExe -ArgumentList @("http", "8080") -PassThru
Write-Host "  PID: $($ngrokProc.Id)" -NoNewline

$publicUrl = $null
for ($i = 0; $i -lt 20; $i++) {
    Start-Sleep -Seconds 1
    Write-Host "." -NoNewline
    try {
        $api    = Invoke-RestMethod -Uri "http://localhost:4040/api/tunnels" -ErrorAction Stop
        $tunnel = $api.tunnels | Where-Object { $_.proto -eq "https" } | Select-Object -First 1
        if ($tunnel) { $publicUrl = $tunnel.public_url; break }
    } catch { }
}
Write-Host ""

if ($publicUrl) { Pass "ngrok tunnel established: $publicUrl" }
else            { Fail "ngrok did not establish a tunnel in time (is the auth token configured?)"; Stop-All; exit 1 }

# ------------------------------------------------------------------
# Assertions: Part 4 healthcheck equivalents
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Part 4: healthcheck assertions --"

# Assert 1: local server returns 200
try {
    $r = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    if ($r.StatusCode -eq 200)               { Pass "Local server: HTTP 200" }
    else                                      { Fail "Local server: expected 200, got $($r.StatusCode)" }
    if ($r.Content -match "Masterclass Chat") { Pass "Local server: page content correct" }
    else                                      { Fail "Local server: 'Masterclass Chat' not found in response body" }
} catch {
    Fail "Local server: request failed - $($_.Exception.Message)"
}

# Assert 2: ngrok API reports the tunnel
try {
    $api    = Invoke-RestMethod -Uri "http://localhost:4040/api/tunnels" -ErrorAction Stop
    $tunnel = $api.tunnels | Where-Object { $_.proto -eq "https" } | Select-Object -First 1
    if ($tunnel)                              { Pass "ngrok API: HTTPS tunnel present ($($tunnel.public_url))" }
    else                                      { Fail "ngrok API: no HTTPS tunnel found" }
} catch {
    Fail "ngrok API: could not reach localhost:4040 - $($_.Exception.Message)"
}

# Assert 3: public URL returns 200 through the tunnel
try {
    $r = Invoke-WebRequest -Uri $publicUrl -TimeoutSec 15 -UseBasicParsing `
         -Headers @{ "ngrok-skip-browser-warning" = "1" } -ErrorAction Stop
    if ($r.StatusCode -eq 200)               { Pass "Public URL: HTTP 200 through tunnel" }
    else                                      { Fail "Public URL: expected 200, got $($r.StatusCode)" }
    if ($r.Content -match "Masterclass Chat") { Pass "Public URL: page content correct through tunnel" }
    else                                      { Fail "Public URL: 'Masterclass Chat' not found in tunneled response" }
} catch {
    if ($_.Exception.Response) {
        Fail "Public URL: HTTP $([int]$_.Exception.Response.StatusCode) through tunnel"
    } else {
        Fail "Public URL: $($_.Exception.Message)"
    }
}

# ------------------------------------------------------------------
# Teardown
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Teardown --"
Stop-All
Write-Host "  Server and ngrok stopped."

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
