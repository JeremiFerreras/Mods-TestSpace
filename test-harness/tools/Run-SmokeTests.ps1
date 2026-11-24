[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path,
    [switch]$AllowChunkGeneration,
    [int]$WaitSeconds = 45
)

$ErrorActionPreference = "Stop"
$HarnessRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$StartServer = Join-Path $PSScriptRoot "Start-TestServer.ps1"
$ReportScript = Join-Path $PSScriptRoot "Generate-Report.ps1"

& $StartServer -RepoRoot $RepoRoot -AllowChunkGeneration:$AllowChunkGeneration
Write-Host "Servidor iniciado. Observando logs durante $WaitSeconds segundos..."
Start-Sleep -Seconds $WaitSeconds
& $ReportScript -RuntimeRoot (Join-Path $HarnessRoot "runtime")

$ReportPath = Join-Path $HarnessRoot "runtime/report.json"
$Report = Get-Content $ReportPath -Raw | ConvertFrom-Json
if ($Report.status -ne "PASS") {
    throw "Smoke test fallido. Revisa $ReportPath"
}
Write-Host "Smoke test del servidor: PASS"
