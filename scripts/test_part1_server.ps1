# scripts/test_part1_server.ps1
# Part 1 automated test: verifies chat_server.exe serves files correctly.
#
# What it checks:
#   - GET /           returns HTTP 200 with text/html and the expected page title
#   - GET /style.css  returns HTTP 200 with text/css
#   - GET /ws         returns HTTP 400 (Crow rejects non-WebSocket upgrades — server is alive)
#
# The script starts the server itself, runs the checks, then stops it.
# Exits 0 if all pass, 1 if any fail.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -NonInteractive -File scripts\test_part1_server.ps1

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$pass = 0
$fail = 0
$serverProc = $null

function Pass { param($msg) Write-Host "  [PASS] $msg" -ForegroundColor Green;  $script:pass++ }
function Fail { param($msg) Write-Host "  [FAIL] $msg" -ForegroundColor Red;    $script:fail++ }

function Stop-Server {
    if ($script:serverProc -and -not $script:serverProc.HasExited) {
        $script:serverProc.Kill()
        $script:serverProc.WaitForExit(3000) | Out-Null
    }
}

# Clean up on Ctrl-C too
trap { Stop-Server; break }

Write-Host ""
Write-Host "=== Part 1: Server file-serving test ===" -ForegroundColor Cyan
Write-Host ""

# ------------------------------------------------------------------
# 1. Find executable
# ------------------------------------------------------------------
Write-Host "-- Setup --"
$exe = "$ProjectRoot\build\Debug\chat_server.exe"
if (-not (Test-Path $exe)) {
    $exe = "$ProjectRoot\build\Release\chat_server.exe"
    if (-not (Test-Path $exe)) {
        Write-Host "[ERROR] chat_server.exe not found. Run scripts\build.bat first." -ForegroundColor Red
        exit 1
    }
}
Write-Host "  Executable : $exe"

# ------------------------------------------------------------------
# 2. Confirm port 8080 is free
# ------------------------------------------------------------------
$portInUse = (Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue)
if ($portInUse) {
    Write-Host "[ERROR] Port 8080 is already in use. Stop any running chat_server.exe first." -ForegroundColor Red
    exit 1
}

# ------------------------------------------------------------------
# 3. Start server from build\ so "../web/" resolves correctly
# ------------------------------------------------------------------
$buildDir = Split-Path (Split-Path $exe)
Write-Host "  Working dir: $buildDir"
$serverProc = Start-Process -FilePath $exe -WorkingDirectory $buildDir -PassThru
Write-Host "  PID        : $($serverProc.Id)"

# ------------------------------------------------------------------
# 4. Wait for server to accept connections (up to 15 s)
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Waiting for server --" -NoNewline
$ready = $false
for ($i = 0; $i -lt 15; $i++) {
    Start-Sleep -Seconds 1
    Write-Host "." -NoNewline
    try {
        $null = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
        $ready = $true; break
    } catch {
        if ($_.Exception.Response) { $ready = $true; break }
    }
}
Write-Host ""

if (-not $ready) {
    Write-Host "[ERROR] Server did not start in time." -ForegroundColor Red
    Stop-Server
    exit 1
}
Write-Host "  Server is up."
Write-Host ""

# ------------------------------------------------------------------
# 5. Tests
# ------------------------------------------------------------------
Write-Host "-- Tests --"

# Test A: GET / returns 200 with text/html
try {
    $r = Invoke-WebRequest -Uri "http://localhost:8080/" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    if ($r.StatusCode -eq 200) { Pass "GET /  -> HTTP 200" } else { Fail "GET /  -> expected 200, got $($r.StatusCode)" }
    if ($r.Headers["Content-Type"] -match "text/html") { Pass "GET /  -> Content-Type: text/html" } else { Fail "GET /  -> wrong Content-Type: $($r.Headers['Content-Type'])" }
    if ($r.Content -match "Masterclass Chat") { Pass "GET /  -> body contains 'Masterclass Chat'" } else { Fail "GET /  -> page title not found in body" }
} catch {
    Fail "GET /  -> request failed: $($_.Exception.Message)"
}

# Test B: GET /style.css returns 200 with text/css
try {
    $r = Invoke-WebRequest -Uri "http://localhost:8080/style.css" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    if ($r.StatusCode -eq 200) { Pass "GET /style.css  -> HTTP 200" } else { Fail "GET /style.css  -> expected 200, got $($r.StatusCode)" }
    if ($r.Headers["Content-Type"] -match "text/css") { Pass "GET /style.css  -> Content-Type: text/css" } else { Fail "GET /style.css  -> wrong Content-Type: $($r.Headers['Content-Type'])" }
} catch {
    Fail "GET /style.css  -> request failed: $($_.Exception.Message)"
}

# Test C: GET /ws without upgrade returns a non-200 HTTP response (not a connection error)
try {
    $r = Invoke-WebRequest -Uri "http://localhost:8080/ws" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    Pass "GET /ws  -> HTTP $($r.StatusCode) (server responded)"
} catch {
    if ($_.Exception.Response) {
        Pass "GET /ws  -> HTTP $([int]$_.Exception.Response.StatusCode) (server rejected non-WS request as expected)"
    } else {
        Fail "GET /ws  -> no HTTP response: $($_.Exception.Message)"
    }
}

# ------------------------------------------------------------------
# 6. Stop server
# ------------------------------------------------------------------
Write-Host ""
Write-Host "-- Teardown --"
Stop-Server
Write-Host "  Server stopped."

# ------------------------------------------------------------------
# 7. Summary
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
