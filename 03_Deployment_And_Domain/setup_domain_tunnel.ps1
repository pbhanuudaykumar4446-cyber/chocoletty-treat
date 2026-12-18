param(
  [Parameter(Mandatory=$true)]
  [string]$DomainName,
  [string]$TunnelName = "chocoletty-treat"
)

$cf = "C:\Program Files (x86)\cloudflared\cloudflared.exe"
if (-not (Test-Path $cf)) {
  Write-Error "cloudflared.exe not found at $cf"
  exit 1
}

Write-Host "1. Sign in to Cloudflare in the browser window that opens and select $DomainName..."
& $cf tunnel login

Write-Host "2. Creating named tunnel '$TunnelName'..."
& $cf tunnel create $TunnelName

Write-Host "3. Routing $DomainName -> $TunnelName..."
& $cf tunnel route dns $TunnelName $DomainName

Write-Host "4. Starting tunnel to http://127.0.0.1:8080..."
& $cf tunnel run --url http://127.0.0.1:8080 $TunnelName
