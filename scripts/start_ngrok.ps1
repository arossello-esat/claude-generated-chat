# scripts/start_ngrok.ps1
# Starts chat_server.exe and an ngrok HTTPS tunnel, then prints the public URL.
#
# Usage (interactive):   powershell -ExecutionPolicy Bypass -File scripts\start_ngrok.ps1
# Usage (non-interactive / Claude Code): powershell -ExecutionPolicy Bypass -NonInteractive -File scripts\start_ngrok.ps1

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot

function Pause-IfInteractive {
    param($msg = "Press Enter to exit")
    try { $null = Read-Host $msg } catch { }
}

Write-Host "=== Masterclass Chat - Start with ngrok ===" -ForegroundColor Cyan
Write-Host ""

# --- 1. Find the executable ---
$exe = "$ProjectRoot\build\Debug\chat_server.exe"
if (-not (Test-Path $exe)) {
    $exe = "$ProjectRoot\build\Release\chat_server.exe"
    if (-not (Test-Path $exe)) {
        Write-Host "[ERROR] chat_server.exe not found." -ForegroundColor Red
        Write-Host "        Run scripts\build.bat first."
        Pause-IfInteractive
        exit 1
    }
}
Write-Host "Found executable: $exe"

# --- 2. Resolve ngrok: prefer bundled binary in build/, then fall back to PATH ---
$ngrokExe = "$ProjectRoot\build\ngrok.exe"
if (Test-Path $ngrokExe) {
    Write-Host "Found bundled ngrok: $ngrokExe"
} elseif (Get-Command ngrok -ErrorAction SilentlyContinue) {
    $ngrokExe = "ngrok"
    Write-Host "Using ngrok from PATH"
} else {
    Write-Host "[ERROR] ngrok not found." -ForegroundColor Red
    Write-Host "        Expected at: $ProjectRoot\build\ngrok.exe"
    Write-Host "        Or install from https://ngrok.com/download and add to PATH."
    Pause-IfInteractive
    exit 1
}

# --- 3. Start the chat server in a new window ---
# Must run from build\ (not build\Debug\) so "../web/" resolves to the project web\ folder
Write-Host "Starting chat server..."
$buildDir = Split-Path (Split-Path $exe)
Start-Process -FilePath $exe -WorkingDirectory $buildDir

# --- 4. Wait for the server to accept connections ---
Write-Host "Waiting for server to be ready..." -NoNewline
$ready = $false
for ($i = 0; $i -lt 15; $i++) {
    Start-Sleep -Seconds 1
    Write-Host "." -NoNewline
    try {
        $null = Invoke-WebRequest -Uri "http://localhost:8080" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
        $ready = $true
        break
    } catch {
        # Any HTTP response (even 4xx) means the server is listening
        if ($_.Exception.Response) { $ready = $true; break }
    }
}
Write-Host ""

if (-not $ready) {
    Write-Host "[ERROR] Server did not become ready in time. Check the server window for errors." -ForegroundColor Red
    Pause-IfInteractive
    exit 1
}
Write-Host "[OK] Server is up." -ForegroundColor Green

# --- 5. Start ngrok in a new window ---
Write-Host "Starting ngrok tunnel..."
Start-Process -FilePath $ngrokExe -ArgumentList @("http", "8080")

# --- 6. Wait for ngrok local API to report the tunnel URL ---
Write-Host "Waiting for ngrok tunnel..." -NoNewline
$publicUrl = $null
for ($i = 0; $i -lt 15; $i++) {
    Start-Sleep -Seconds 1
    Write-Host "." -NoNewline
    try {
        $api = Invoke-RestMethod -Uri "http://localhost:4040/api/tunnels" -ErrorAction Stop
        $tunnel = $api.tunnels | Where-Object { $_.proto -eq "https" } | Select-Object -First 1
        if ($tunnel) {
            $publicUrl = $tunnel.public_url
            break
        }
    } catch { }
}
Write-Host ""

if (-not $publicUrl) {
    Write-Host "[WARN] Could not read tunnel URL from ngrok API." -ForegroundColor Yellow
    Write-Host "       Open the ngrok window and copy the 'Forwarding' HTTPS URL manually."
} else {
    Write-Host ""
    Write-Host "Chat server is live!" -ForegroundColor Green
    Write-Host ""
    Write-Host "  Public URL : $publicUrl" -ForegroundColor Cyan
    Write-Host "  Local URL  : http://localhost:8080"
    Write-Host ""
    Write-Host "Share the public URL with alumni."
}

Write-Host ""
Pause-IfInteractive "Press Enter to exit this window (server and ngrok keep running)"
