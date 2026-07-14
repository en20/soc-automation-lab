<#
.SYNOPSIS
  Export named Docker volumes + bind-mount data folders for moving the lab to another Windows PC.
#>
[CmdletBinding()]
param(
    [string]$OutDir = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $OutDir) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $OutDir = Join-Path $Root "lab-artifacts\exports\$stamp"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
Set-Location $Root

Write-Host "[..] Stopping stack for consistent export..." -ForegroundColor Cyan
docker compose --env-file .env stop

$bindZip = Join-Path $OutDir "bind-data.zip"
if (Test-Path (Join-Path $Root "data")) {
    Compress-Archive -Path (Join-Path $Root "data\*") -DestinationPath $bindZip -Force
    Write-Host "[OK] Wrote $bindZip" -ForegroundColor Green
}

$vols = docker volume ls --format "{{.Name}}" | Where-Object { $_ -match "soc-lab|wazuh" }
$volDir = Join-Path $OutDir "volumes"
New-Item -ItemType Directory -Force -Path $volDir | Out-Null
foreach ($v in $vols) {
    Write-Host "[..] Exporting volume $v" -ForegroundColor Cyan
    docker run --rm -v "${v}:/v:ro" -v "${volDir}:/backup" alpine tar cf "/backup/$v.tar" -C /v .
}

if (Test-Path (Join-Path $Root ".env")) {
    Copy-Item (Join-Path $Root ".env") (Join-Path $OutDir ".env.backup")
    Write-Host "[OK] Copied .env.backup - transfer privately, never commit." -ForegroundColor Yellow
}

Write-Host "[OK] Export complete: $OutDir" -ForegroundColor Green
Write-Host "Also export from UIs:"
Write-Host "  - Shuffle: download workflow JSON"
Write-Host "  - TheHive: note org users + SOAR API key"
