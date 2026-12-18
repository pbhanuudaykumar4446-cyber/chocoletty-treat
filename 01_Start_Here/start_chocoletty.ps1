$startHereDir = $PSScriptRoot
$projectRoot = Split-Path -Parent $startHereDir
$ws = Join-Path $projectRoot "web_server"
Set-Location $ws

# Refresh standalone offline catalog with latest products & logo
$bundleScript = Join-Path $ws "build_offline_bundle.ps1"
if (Test-Path $bundleScript) {
  Write-Host "Refreshing standalone offline catalog..."
  & powershell -ExecutionPolicy Bypass -File $bundleScript
}

# Compile Java server if needed
$javaSrc = Join-Path $ws "ChocolettyServer.java"
$classFile = Join-Path $ws "build\ChocolettyServer.class"
$needsCompile = (-not (Test-Path $classFile)) -or ((Get-Item $javaSrc).LastWriteTime -gt (Get-Item $classFile).LastWriteTime)
if ($needsCompile) {
  if (-not (Test-Path (Join-Path $ws "build"))) { New-Item -ItemType Directory -Path (Join-Path $ws "build") | Out-Null }
  Write-Host "Compiling ChocolettyServer.java..."
  javac -d build ChocolettyServer.java
}

$alreadyListening = Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue
if (-not $alreadyListening) {
  Write-Host "Starting Chocoletty Web Server on port 8080..."
  Start-Process -FilePath "java" -ArgumentList "-cp build ChocolettyServer 8080" -WorkingDirectory $ws -WindowStyle Minimized
  Start-Sleep -Seconds 2
} else {
  Write-Host "Chocoletty Server is already running on port 8080!"
}

Write-Host ""
Write-Host "Local PC Links:"
Write-Host "  User Storefront: http://localhost:8080/user"
Write-Host "  Admin Panel:     http://localhost:8080/admin"
Write-Host "  Offline File:    $(Join-Path $startHereDir 'Chocoletty_Treat_Offline.html')"
Write-Host ""

$cf = "C:\Program Files (x86)\cloudflared\cloudflared.exe"
$cfRunning = Get-Process -Name "cloudflared" -ErrorAction SilentlyContinue
$linkFile = Join-Path $startHereDir "CURRENT_LIVE_LINK.txt"

if ((Test-Path $cf) -and (-not $cfRunning)) {
  Write-Host "Starting Cloudflare Public Tunnel (saving live URL to CURRENT_LIVE_LINK.txt)..."
  $saved = $false
  & $cf tunnel --url http://127.0.0.1:8080 --no-autoupdate 2>&1 | ForEach-Object {
    $line = "$_"
    Write-Host $line
    if (-not $saved -and $line -match '(https://[a-z0-9-]+\.trycloudflare\.com)') {
      $url = $matches[1]
      $saved = $true
      $txt = @(
        "Chocoletty Treat - Latest Live Links (Updated $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))"
        "Customer Storefront: $url/user"
        "Admin Panel:         $url/admin"
        "Offline File Download: $url/chocoletty-offline.html?download=1"
        ""
        "Note: Quick Cloudflare links stay online while this PC & tunnel remain running."
        "For offline viewing anytime, open 01_Start_Here\Chocoletty_Treat_Offline.html or install the PWA!"
      ) -join "`r`n"
      [System.IO.File]::WriteAllText($linkFile, $txt, [System.Text.Encoding]::UTF8)
    }
  }
} elseif ($cfRunning) {
  Write-Host "Cloudflare Public Tunnel is already running!"
  if (Test-Path $linkFile) {
    Get-Content $linkFile | Write-Host
  }
  Start-Process "http://localhost:8080/user"
} else {
  Start-Process "http://localhost:8080/user"
}
