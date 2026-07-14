<#
.SYNOPSIS
  Pull small Ollama model inside the ollama container (profile ai).
#>
[CmdletBinding()]
param(
    [string]$Model
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$envFile = Join-Path $Root ".env"
if (-not $Model -and (Test-Path $envFile)) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*OLLAMA_MODEL=(.+)$') { $Model = $Matches[1].Trim() }
    }
}
if (-not $Model) { $Model = "llama3.2:1b" }

$running = docker ps --filter "name=soc-lab-ollama" --format "{{.Names}}" 2>$null
if (-not $running) {
    # compose project name prefixes differently; try generic
    $running = docker ps --format "{{.Names}}" | Select-String -Pattern "ollama"
}
if (-not $running) {
    Write-Host "[..] Starting ollama profile..." -ForegroundColor Cyan
    Set-Location $Root
    docker compose --env-file .env --profile ai up -d ollama
}

Write-Host "[..] Pulling model $Model (may take a while)..." -ForegroundColor Cyan
docker compose --env-file .env --profile ai exec ollama ollama pull $Model
Write-Host "[OK] Model ready. Shuffle HTTP node should call http://ollama:11434/api/generate" -ForegroundColor Green
