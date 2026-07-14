<#
.SYNOPSIS
  Install Sysmon64 with lab config (SwiftOnSecurity download with local fallback).
.NOTES
  Must run elevated (Administrator).
#>
[CmdletBinding()]
param(
    [string]$InstallDir = "$env:ProgramFiles\Sysmon"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$configPath = Join-Path $Root "configs\sysmon\sysmonconfig.xml"
$artifactDir = Join-Path $Root "lab-artifacts"
New-Item -ItemType Directory -Force -Path $artifactDir, $InstallDir | Out-Null

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[ERROR] Run this script as Administrator." -ForegroundColor Red
    exit 1
}

$minimal = Join-Path $Root "configs\sysmon\sysmonconfig-minimal.xml"
$url = "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml"
Write-Host "[..] Downloading SwiftOnSecurity sysmon config (recommended)..." -ForegroundColor Cyan
try {
    Invoke-WebRequest -Uri $url -OutFile $configPath -UseBasicParsing
} catch {
    Write-Host "[WARN] Download failed - using bundled minimal config." -ForegroundColor Yellow
    Copy-Item $minimal $configPath -Force
}

$sysmonZip = Join-Path $artifactDir "Sysmon.zip"
$sysmonExe = Join-Path $InstallDir "Sysmon64.exe"

if (-not (Test-Path $sysmonExe)) {
    Write-Host "[..] Downloading Sysmon from Microsoft Sysinternals..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri "https://download.sysinternals.com/files/Sysmon.zip" -OutFile $sysmonZip -UseBasicParsing
    Expand-Archive -Path $sysmonZip -DestinationPath (Join-Path $artifactDir "sysmon-extract") -Force
    Copy-Item (Join-Path $artifactDir "sysmon-extract\Sysmon64.exe") $sysmonExe -Force
}

$existing = Get-Service -Name "Sysmon64" -ErrorAction SilentlyContinue
if ($existing) {
    Write-Host "[..] Updating Sysmon configuration..." -ForegroundColor Cyan
    & $sysmonExe -c $configPath
} else {
    Write-Host "[..] Installing Sysmon64..." -ForegroundColor Cyan
    & $sysmonExe -accepteula -i $configPath
}

Start-Sleep -Seconds 2
Get-Service Sysmon64 | Format-Table Name, Status, StartType
Write-Host "[OK] Sysmon installed/updated. Event Viewer: Microsoft-Windows-Sysmon/Operational" -ForegroundColor Green
