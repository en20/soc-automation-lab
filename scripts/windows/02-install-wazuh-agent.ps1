<#
.SYNOPSIS
  Install / configure Wazuh agent 4.10.x and forward Sysmon Operational channel.
.NOTES
  Run as Administrator. Start Docker lab first so manager enrollment (1515) is reachable.
#>
[CmdletBinding()]
param(
    [string]$ManagerHost,
    [string]$AgentName
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[ERROR] Run this script as Administrator." -ForegroundColor Red
    exit 1
}

# Load .env if present
$envFile = Join-Path $Root ".env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*#' -or $_ -match '^\s*$') { return }
        $k, $v = $_.Split('=', 2)
        if ($k -and $v) { Set-Item -Path "Env:$($k.Trim())" -Value $v.Trim() }
    }
}

if (-not $ManagerHost) { $ManagerHost = if ($env:WAZUH_MANAGER_HOST) { $env:WAZUH_MANAGER_HOST } else { "127.0.0.1" } }
if (-not $AgentName) { $AgentName = if ($env:WAZUH_AGENT_NAME) { $env:WAZUH_AGENT_NAME } else { "soc-lab-endpoint" } }

$artifactDir = Join-Path $Root "lab-artifacts"
New-Item -ItemType Directory -Force -Path $artifactDir | Out-Null
$msi = Join-Path $artifactDir "wazuh-agent-4.10.4-1.msi"

if (-not (Test-Path $msi)) {
    Write-Host "[..] Downloading Wazuh agent 4.10.4 MSI..." -ForegroundColor Cyan
    Invoke-WebRequest -Uri "https://packages.wazuh.com/4.x/windows/wazuh-agent-4.10.4-1.msi" -OutFile $msi -UseBasicParsing
}

Write-Host "[..] Installing agent -> manager $ManagerHost name=$AgentName" -ForegroundColor Cyan
$args = "/i `"$msi`" /q WAZUH_MANAGER=`"$ManagerHost`" WAZUH_AGENT_NAME=`"$AgentName`""
Start-Process msiexec.exe -ArgumentList $args -Wait -NoNewWindow

$ossec = Join-Path $env:ProgramFiles "ossec-agent\ossec.conf"
if (-not (Test-Path $ossec)) {
    Write-Host "[ERROR] ossec.conf not found at $ossec" -ForegroundColor Red
    exit 1
}

# Ensure Sysmon channel forward
$conf = Get-Content $ossec -Raw
if ($conf -notmatch "Microsoft-Windows-Sysmon/Operational") {
    $snippet = @"

  <localfile>
    <location>Microsoft-Windows-Sysmon/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>
"@
    $conf = $conf -replace "</ossec_config>", "$snippet`r`n</ossec_config>"
    # Only first </ossec_config> ideally — Windows agent usually has one block
    Set-Content -Path $ossec -Value $conf -Encoding UTF8
    Write-Host "[OK] Added Sysmon Operational localfile to ossec.conf" -ForegroundColor Green
} else {
    Write-Host "[OK] Sysmon localfile already present" -ForegroundColor Green
}

Restart-Service -Name WazuhSvc -Force -ErrorAction SilentlyContinue
Start-Service -Name WazuhSvc -ErrorAction SilentlyContinue
Get-Service WazuhSvc | Format-Table Name, Status, StartType

Write-Host @"
[OK] Agent installed.

Verify in Wazuh dashboard -> Agents that '$AgentName' is active.
If enrollment fails, check Docker published ports 1514/1515 and Windows firewall.
"@ -ForegroundColor Green
