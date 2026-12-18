$ErrorActionPreference = "Stop"

$webServerDir = $PSScriptRoot
$projectRoot = Split-Path -Parent $webServerDir
$publicDir = Join-Path $webServerDir "public"
$assetsDir = Join-Path $webServerDir "assets"
$uploadsDir = Join-Path $webServerDir "data\uploads"
$stateFile = Join-Path $webServerDir "data\state.json"
$tailwindFile = Join-Path $publicDir "vendor\tailwindcss.min.js"

$outPublic = Join-Path $publicDir "chocoletty-offline.html"
$outStartHere = Join-Path $projectRoot "01_Start_Here\Chocoletty_Treat_Offline.html"

function Get-MimeType([string]$path) {
  switch ([System.IO.Path]::GetExtension($path).ToLowerInvariant()) {
    ".jpg"  { return "image/jpeg" }
    ".jpeg" { return "image/jpeg" }
    ".png"  { return "image/png" }
    ".webp" { return "image/webp" }
    ".svg"  { return "image/svg+xml" }
    ".mp4"  { return "video/mp4" }
    ".webm" { return "video/webm" }
    ".mov"  { return "video/quicktime" }
    ".m4v"  { return "video/mp4" }
    default { return "application/octet-stream" }
  }
}

function ConvertTo-DataUri([string]$filePath) {
  $mime = Get-MimeType $filePath
  $bytes = [System.IO.File]::ReadAllBytes($filePath)
  $b64 = [Convert]::ToBase64String($bytes)
  return "data:$mime;base64,$b64"
}

$html = [System.IO.File]::ReadAllText((Join-Path $publicDir "index.html"), [System.Text.Encoding]::UTF8)

$stateObj = $null
if (Test-Path $stateFile) {
  $rawState = [System.IO.File]::ReadAllText($stateFile, [System.Text.Encoding]::UTF8)
  if (-not [string]::IsNullOrWhiteSpace($rawState)) {
    $stateObj = $rawState | ConvertFrom-Json
  }
}

$embeddedAssets = @{}
$assetAliases = @{}
$hashToUrl = @{}
$allowedExts = @(".jpg", ".jpeg", ".png", ".webp", ".svg", ".mp4", ".webm", ".mov", ".m4v")

if (Test-Path $assetsDir) {
  Get-ChildItem -Path $assetsDir -File | ForEach-Object {
    if ($allowedExts -contains $_.Extension.ToLowerInvariant()) {
      $u = "/assets/$($_.Name)"
      $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash
      if ($hashToUrl.ContainsKey($h)) {
        $assetAliases[$u] = $hashToUrl[$h]
      } else {
        $hashToUrl[$h] = $u
        $embeddedAssets[$u] = ConvertTo-DataUri $_.FullName
      }
    }
  }
}

$refUrls = New-Object System.Collections.Generic.List[string]
if ($null -ne $stateObj) {
  if ($stateObj.logoDataUrl) { [void]$refUrls.Add([string]$stateObj.logoDataUrl) }
  if ($stateObj.products) {
    foreach ($p in $stateObj.products) {
      if ($p.images) {
        foreach ($img in $p.images) { [void]$refUrls.Add([string]$img) }
      }
      if ($p.videoUrl) { [void]$refUrls.Add([string]$p.videoUrl) }
    }
  }
  if ($stateObj.reels) {
    foreach ($r in $stateObj.reels) {
      if ($r.previewImg) { [void]$refUrls.Add([string]$r.previewImg) }
      if ($r.videoUrl) { [void]$refUrls.Add([string]$r.videoUrl) }
    }
  }
}

foreach ($u in ($refUrls | Select-Object -Unique)) {
  if ($u -and $u.StartsWith("/uploads/")) {
    $rel = $u.Substring("/uploads/".Length)
    $upPath = Join-Path $uploadsDir $rel
    if ((Test-Path $upPath) -and ($allowedExts -contains [System.IO.Path]::GetExtension($upPath).ToLowerInvariant())) {
      $h = (Get-FileHash $upPath -Algorithm SHA256).Hash
      if ($hashToUrl.ContainsKey($h)) {
        $assetAliases[$u] = $hashToUrl[$h]
      } else {
        $hashToUrl[$h] = $u
        $embeddedAssets[$u] = ConvertTo-DataUri $upPath
      }
    }
  }
}

$stateJson = if ($null -ne $stateObj) { ($stateObj | ConvertTo-Json -Depth 20 -Compress) } else { "{}" }
$assetsJson = ($embeddedAssets | ConvertTo-Json -Depth 5 -Compress)
$aliasesJson = ($assetAliases | ConvertTo-Json -Depth 5 -Compress)

$stateJson = $stateJson.Replace("</", "<\/")
$assetsJson = $assetsJson.Replace("</", "<\/")
$aliasesJson = $aliasesJson.Replace("</", "<\/")

$modeScript = "<script>window.CHOCOLETTY_DEFAULT_MODE = 'user';</script>"
$bundleScript = "<script>window.CHOCOLETTY_OFFLINE_BUNDLE = true; window.CHOCOLETTY_EMBEDDED_STATE = $stateJson; window.CHOCOLETTY_EMBEDDED_ASSETS = $assetsJson; window.CHOCOLETTY_ASSET_ALIASES = $aliasesJson;</script>"

$html = $html.Replace("<!--MODE_INJECT-->", $modeScript)
$html = $html.Replace("<!--OFFLINE_BUNDLE_INJECT-->", $bundleScript)
$html = $html.Replace('  <link rel="manifest" href="/manifest.webmanifest" />' + "`r`n", "")
$html = $html.Replace('  <link rel="manifest" href="/manifest.webmanifest" />' + "`n", "")

$iconPath = Join-Path $publicDir "icon.svg"
if (Test-Path $iconPath) {
  $iconUri = ConvertTo-DataUri $iconPath
  $html = $html.Replace('href="/icon.svg"', "href=`"$iconUri`"")
}

if (Test-Path $tailwindFile) {
  $tw = [System.IO.File]::ReadAllText($tailwindFile, [System.Text.Encoding]::UTF8)
  $tw = $tw.Replace("</script", "<\/script")
  $html = $html.Replace('<script src="/vendor/tailwindcss.min.js"></script>', "<script>$tw</script>")
}

[System.IO.File]::WriteAllText($outPublic, $html, [System.Text.Encoding]::UTF8)
[System.IO.File]::WriteAllText($outStartHere, $html, [System.Text.Encoding]::UTF8)

$mb = [math]::Round((Get-Item $outStartHere).Length / 1MB, 2)
Write-Host "Built offline bundle: $outStartHere ($mb MB) with $($embeddedAssets.Count) unique embedded assets ($($assetAliases.Count) deduplicated aliases)."
