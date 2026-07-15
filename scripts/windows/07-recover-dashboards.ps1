<#
.SYNOPSIS
  Recover unstable/not-ready dashboards (Wazuh / Shuffle / TheHive).
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root

Write-Host "[..] Recreating DB-backed services with named volumes..." -ForegroundColor Cyan
docker compose --env-file .env up -d --force-recreate `
  shuffle-opensearch `
  wazuh.indexer `
  cassandra `
  thehive-elasticsearch

Write-Host "[..] Waiting 45s for DBs..." -ForegroundColor Cyan
Start-Sleep -Seconds 45

Write-Host "[..] Restarting apps that depend on DBs..." -ForegroundColor Cyan
docker compose --env-file .env up -d --force-recreate `
  shuffle-backend `
  shuffle-frontend `
  shuffle-orborus `
  wazuh.manager `
  wazuh.dashboard `
  thehive

Write-Host "[..] Waiting 30s..." -ForegroundColor Cyan
Start-Sleep -Seconds 30

Write-Host ""
Write-Host "=== docker compose ps ===" -ForegroundColor Green
docker compose ps

Write-Host ""
Write-Host "=== recent failures (if any) ===" -ForegroundColor Yellow
docker compose ps -a --format "table {{.Name}}\t{{.Status}}"

Write-Host ""
Write-Host "Test URLs:" -ForegroundColor Green
Write-Host "  https://localhost:443"
Write-Host "  http://localhost:3001"
Write-Host "  http://localhost:9000"
Write-Host ""
Write-Host "If still broken, paste:" -ForegroundColor Yellow
Write-Host "  docker logs shuffle-opensearch --tail 50"
Write-Host "  docker logs soc-lab-wazuh.indexer-1 --tail 50"
Write-Host "  docker logs soc-lab-thehive-1 --tail 50"
