<#
.SYNOPSIS
  Fix OpenSearch/Wazuh indexer crash-loops on Docker Desktop (vm.max_map_count + recreate).
#>
[CmdletBinding()]
param(
    [switch]$PauseTheHive
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root

Write-Host "[..] Raising vm.max_map_count inside WSL (needed by OpenSearch/ES)..." -ForegroundColor Cyan
$wslOk = $false
foreach ($distro in @("docker-desktop", "Ubuntu", "Ubuntu-22.04", "Ubuntu-24.04")) {
    try {
        wsl -d $distro -u root -e sysctl -w vm.max_map_count=262144 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] vm.max_map_count=262144 via $distro" -ForegroundColor Green
            $wslOk = $true
            break
        }
    } catch { }
}
if (-not $wslOk) {
    Write-Host "[WARN] Could not set vm.max_map_count via wsl. Continuing anyway." -ForegroundColor Yellow
    Write-Host "       Try manually: wsl -d docker-desktop -u root -e sysctl -w vm.max_map_count=262144" -ForegroundColor Yellow
}

if ($PauseTheHive) {
    Write-Host "[..] Pausing TheHive stack to free RAM..." -ForegroundColor Yellow
    docker compose --env-file .env stop thehive cassandra thehive-elasticsearch | Out-Null
}

Write-Host "[..] Recreating indexers..." -ForegroundColor Cyan
docker compose --env-file .env up -d --force-recreate shuffle-opensearch wazuh.indexer

Write-Host "[..] Waiting 60s..." -ForegroundColor Cyan
Start-Sleep -Seconds 60

Write-Host ""
Write-Host "=== STATUS (indexers should stay Up for >30s, not reset to 1s) ===" -ForegroundColor Green
docker compose ps shuffle-opensearch wazuh.indexer wazuh.dashboard thehive shuffle-frontend

Write-Host ""
Write-Host "=== shuffle-opensearch logs ===" -ForegroundColor Yellow
docker logs shuffle-opensearch --tail 40 2>&1

Write-Host ""
Write-Host "=== wazuh.indexer logs ===" -ForegroundColor Yellow
docker logs soc-lab-wazuh.indexer-1 --tail 40 2>&1
