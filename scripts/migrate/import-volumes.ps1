<#
.SYNOPSIS
  Import previously exported bind-data + named volumes on a new Windows PC.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ExportDir
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root

if (-not (Test-Path $ExportDir)) {
    Write-Host "[ERROR] ExportDir not found: $ExportDir" -ForegroundColor Red
    exit 1
}

$bindZip = Join-Path $ExportDir "bind-data.zip"
if (Test-Path $bindZip) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Root "data") | Out-Null
    Expand-Archive -Path $bindZip -DestinationPath (Join-Path $Root "data") -Force
    Write-Host "[OK] Restored bind-mount data/" -ForegroundColor Green
}

$envBackup = Join-Path $ExportDir ".env.backup"
if (Test-Path $envBackup) {
    Copy-Item $envBackup (Join-Path $Root ".env") -Force
    Write-Host "[OK] Restored .env" -ForegroundColor Green
} elseif (-not (Test-Path (Join-Path $Root ".env"))) {
    Copy-Item (Join-Path $Root ".env.example") (Join-Path $Root ".env")
    Write-Host "[WARN] No .env.backup - created from example; fill secrets." -ForegroundColor Yellow
}

Write-Host "[..] Creating containers so named volumes exist..." -ForegroundColor Cyan
docker compose --env-file .env create 2>$null

$volDir = Join-Path $ExportDir "volumes"
if (Test-Path $volDir) {
    Get-ChildItem $volDir -Filter "*.tar" | ForEach-Object {
        $name = $_.BaseName
        Write-Host "[..] Restoring volume $name" -ForegroundColor Cyan
        docker run --rm -v "${name}:/v" -v "$($_.DirectoryName):/backup" alpine sh -c "cd /v && tar xf /backup/$($_.Name)"
    }
}

Write-Host "[OK] Import done. Run .\scripts\windows\start-lab.ps1" -ForegroundColor Green
