<#
.SYNOPSIS
  Bootstrap Wazuh TLS certs, ensure data dirs, start SOC lab stack.
.NOTES
  Requires Docker Desktop (WSL2) running.
#>
[CmdletBinding()]
param(
    [switch]$WithAi,
    [switch]$SkipCerts
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root

function Test-Docker {
    try {
        docker version --format '{{.Server.Version}}' | Out-Null
        return $true
    } catch {
        return $false
    }
}

if (-not (Test-Docker)) {
    Write-Host "[ERROR] Docker is not available." -ForegroundColor Red
    Write-Host "Install Docker Desktop for Windows (WSL2 backend):" -ForegroundColor Red
    Write-Host "  https://docs.docker.com/desktop/setup/install/windows-install/" -ForegroundColor Red
    Write-Host "Then start Docker Desktop and re-run this script." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path "$Root\.env")) {
    Copy-Item "$Root\.env.example" "$Root\.env"
    Write-Host "[OK] Created .env from .env.example - edit secrets before production use." -ForegroundColor Yellow
}

@(
    "data\shuffle\apps",
    "data\shuffle\files",
    "data\shuffle\opensearch",
    "data\thehive\files",
    "data\thehive\cassandra",
    "data\thehive\elasticsearch",
    "lab-artifacts"
) | ForEach-Object {
    New-Item -ItemType Directory -Force -Path (Join-Path $Root $_) | Out-Null
}

$certsDir = Join-Path $Root "configs\wazuh-docker\wazuh_indexer_ssl_certs"
$marker = Join-Path $certsDir "root-ca.pem"
if (-not $SkipCerts) {
    if (-not (Test-Path $marker)) {
        Write-Host "[..] Generating Wazuh indexer TLS certificates..." -ForegroundColor Cyan
        Push-Location (Join-Path $Root "configs\wazuh-docker")
        try {
            docker compose -f generate-indexer-certs.yml run --rm generator
        } finally {
            Pop-Location
        }
        if (-not (Test-Path $marker)) {
            Write-Host "[ERROR] Cert generation failed - root-ca.pem missing." -ForegroundColor Red
            exit 1
        }
        Write-Host "[OK] Certificates generated." -ForegroundColor Green
    } else {
        Write-Host "[OK] Wazuh certs already present." -ForegroundColor Green
    }
}

Write-Host "[..] Starting stack (first pull can take several minutes)..." -ForegroundColor Cyan
$composeArgs = @("compose", "--env-file", ".env", "up", "-d")
if ($WithAi) {
    $composeArgs = @("compose", "--env-file", ".env", "--profile", "ai", "up", "-d")
}

& docker @composeArgs
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] docker compose up failed." -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host ""
Write-Host "[OK] Stack start requested." -ForegroundColor Green
Write-Host "Dashboards:"
Write-Host "  Wazuh:    https://localhost:443  (admin / SecretPassword)"
Write-Host "  Shuffle:  http://localhost:3001  (admin / shuffleadmin)"
Write-Host "  TheHive:  http://localhost:9000  (create org on first login)"
Write-Host ""
Write-Host "Next:"
Write-Host "  1. .\scripts\windows\01-install-sysmon.ps1          (Admin)"
Write-Host "  2. .\scripts\windows\02-install-wazuh-agent.ps1     (Admin)"
Write-Host "  3. Follow docs\SHUFFLE_CHECKLIST.md"
Write-Host "  4. .\scripts\windows\05-set-shuffle-webhook.ps1"
Write-Host "  5. .\scripts\windows\03-lab-trigger-safe.ps1"
Write-Host ""
Write-Host "Optional AI: .\scripts\windows\start-lab.ps1 -WithAi"
Write-Host "Status: docker compose ps"
