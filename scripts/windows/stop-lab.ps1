<#
.SYNOPSIS
  Stop SOC lab containers (keeps volumes/data).
#>
[CmdletBinding()]
param(
    [switch]$WithAi,
    [switch]$RemoveVolumes
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root

$argsList = @("compose", "--env-file", ".env", "down")
if ($WithAi) {
    $argsList = @("compose", "--env-file", ".env", "--profile", "ai", "down")
}
if ($RemoveVolumes) {
    $argsList += "--volumes"
    Write-Host "[WARN] Removing named volumes - Wazuh state will be wiped." -ForegroundColor Yellow
}

& docker @argsList
Write-Host "[OK] Stack stopped." -ForegroundColor Green
