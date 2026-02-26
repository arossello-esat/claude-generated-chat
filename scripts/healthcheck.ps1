# scripts/healthcheck.ps1
# Verifies that the chat server and ngrok tunnel are reachable.
# Exits with code 0 if all checks pass, 1 if any check fails.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\healthcheck.ps1

$allOk = $true

function Check-Ok   { param($msg) Write-Host "  [OK]   $msg" -ForegroundColor Green  }
function Check-Fail { param($msg) Write-Host "  [FAIL] $msg" -ForegroundColor Red; $script:allOk = $false }
function Check-Warn { param($msg) Write-Host "  [WARN] $msg" -ForegroundColor Yellow }
function Pause-IfInteractive {
    param($msg = "Press Enter to exit")
    try { $null = Read-Host $msg } catch { }
}

Write-Host ""
Write-Host "=== Masterclass Chat - Health Check ===" -ForegroundColor Cyan
Write-Host ""

# --- 1. Local server ---
Write-Host "1. Local server  http://localhost:8080"
try {
    $r = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    Check-Ok "HTTP $($r.StatusCode) - server is responding"
} catch {
    Check-Fail "Could not reach server: $($_.Exception.Message)"
    Write-Host "   Make sure chat_server.exe is running." -ForegroundColor DarkGray
}

Write-Host ""

# --- 2. ngrok tunnel ---
Write-Host "2. ngrok tunnel  http://localhost:4040/api/tunnels"
$publicUrl = $null
try {
    $api = Invoke-RestMethod -Uri "http://localhost:4040/api/tunnels" -TimeoutSec 5 -ErrorAction Stop
    $tunnel = $api.tunnels | Where-Object { $_.proto -eq "https" } | Select-Object -First 1
    if ($tunnel) {
        $publicUrl = $tunnel.public_url
        Check-Ok "Tunnel active: $publicUrl"
    } else {
        Check-Fail "ngrok is running but no HTTPS tunnel was found"
    }
} catch {
    Check-Fail "ngrok API not reachable: $($_.Exception.Message)"
    Write-Host "   Make sure ngrok is running (run scripts\start_ngrok.ps1)." -ForegroundColor DarkGray
}

Write-Host ""

# --- 3. Public URL reachable (only if tunnel was found) ---
if ($publicUrl) {
    Write-Host "3. Public URL    $publicUrl"
    try {
        # ngrok-skip-browser-warning bypasses the free-tier interstitial page
        $r = Invoke-WebRequest -Uri $publicUrl -TimeoutSec 10 -UseBasicParsing `
             -Headers @{ "ngrok-skip-browser-warning" = "1" } -ErrorAction Stop
        Check-Ok "HTTP $($r.StatusCode) - tunnel is forwarding correctly"
    } catch {
        # A 4xx/5xx still means the tunnel is up; log but don't fail
        if ($_.Exception.Response) {
            $code = [int]$_.Exception.Response.StatusCode
            Check-Warn "HTTP $code from tunnel - tunnel is up but server returned an error"
        } else {
            Check-Fail "Could not reach public URL: $($_.Exception.Message)"
        }
    }
    Write-Host ""
}

# --- Summary ---
Write-Host "=======================================" -ForegroundColor Cyan
if ($allOk) {
    Write-Host "All checks passed. Ready to share with alumni." -ForegroundColor Green
} else {
    Write-Host "One or more checks failed. See above." -ForegroundColor Red
}
Write-Host ""

Pause-IfInteractive
exit $(if ($allOk) { 0 } else { 1 })
