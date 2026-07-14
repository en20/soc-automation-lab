<#
.SYNOPSIS
  SAFE lab trigger for work PC — no malware.
  Copies a benign binary to lab-artifacts\soc-lab-trigger.exe and executes it.
  Fires Wazuh rule 100003 (image ends with soc-lab-trigger.exe).
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$outDir = Join-Path $Root "lab-artifacts"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$target = Join-Path $outDir "soc-lab-trigger.exe"
# whoami.exe is small, signed, and produces Sysmon Event ID 1 with hashes
$source = Join-Path $env:SystemRoot "System32\whoami.exe"
Copy-Item -Path $source -Destination $target -Force

Write-Host "[..] Executing safe trigger: $target" -ForegroundColor Cyan
$p = Start-Process -FilePath $target -PassThru -Wait -NoNewWindow
Write-Host "[OK] Exit code $($p.ExitCode). Expect Wazuh rule 100003 + Shuffle webhook within ~1-2 min." -ForegroundColor Green
Write-Host "     Do NOT use 04-lab-trigger-mimikatz.ps1 on corporate machines." -ForegroundColor Yellow
