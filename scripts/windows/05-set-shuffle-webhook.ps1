<#
.SYNOPSIS
  Patch Wazuh manager Shuffle integration hook_url and restart manager container.
#>
[CmdletBinding()]
param(
    [string]$WebhookUrl
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$envFile = Join-Path $Root ".env"
$conf = Join-Path $Root "configs\wazuh-docker\wazuh_cluster\wazuh_manager.conf"

if (-not $WebhookUrl -and (Test-Path $envFile)) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*SHUFFLE_WEBHOOK_URL=(.+)$') { $WebhookUrl = $Matches[1].Trim() }
    }
}

if (-not $WebhookUrl -or $WebhookUrl -match "REPLACE_ME") {
    Write-Host "[ERROR] Set SHUFFLE_WEBHOOK_URL in .env to the URL from Shuffle (Workflow -> webhook)." -ForegroundColor Red
    Write-Host "Example (docker-network form for manager container):" -ForegroundColor Red
    Write-Host "  SHUFFLE_WEBHOOK_URL=http://shuffle-backend:5001/api/v1/hooks/webhook_<uuid>" -ForegroundColor Red
    exit 1
}

if ($WebhookUrl -match "localhost:3001" -or $WebhookUrl -match "127\.0\.0\.1:3001") {
    $WebhookUrl = $WebhookUrl -replace "https?://(localhost|127\.0\.0\.1):3001", "http://shuffle-backend:5001"
    Write-Host "[..] Rewrote host webhook to in-docker URL: $WebhookUrl" -ForegroundColor Yellow
}
if ($WebhookUrl -match "localhost:5001" -or $WebhookUrl -match "127\.0\.0\.1:5001") {
    $WebhookUrl = $WebhookUrl -replace "https?://(localhost|127\.0\.0\.1):5001", "http://shuffle-backend:5001"
}

$raw = Get-Content $conf -Raw
if ($raw -notmatch "<hook_url>") {
    Write-Host "[ERROR] No <hook_url> found in wazuh_manager.conf" -ForegroundColor Red
    exit 1
}

$updated = [regex]::Replace($raw, "<hook_url>[^<]*</hook_url>", "<hook_url>$WebhookUrl</hook_url>")
Set-Content -Path $conf -Value $updated -Encoding UTF8
Write-Host "[OK] Patched hook_url in wazuh_manager.conf" -ForegroundColor Green

Set-Location $Root
docker compose --env-file .env up -d --force-recreate wazuh.manager
Write-Host "[OK] wazuh.manager recreated. Trigger the lab and watch Shuffle executions." -ForegroundColor Green
