[CmdletBinding()]
param(
    [string]$RuntimeRoot = (Resolve-Path (Join-Path $PSScriptRoot "../runtime")).Path
)

$ErrorActionPreference = "Stop"
$ServerRoot = Join-Path $RuntimeRoot "server"
$MetricsPath = Join-Path $ServerRoot "logs/metrics.csv"
$ReportJson = Join-Path $RuntimeRoot "report.json"
$ReportMd = Join-Path $RuntimeRoot "report.md"
$Rows = if (Test-Path $MetricsPath) { Import-Csv $MetricsPath } else { @() }
$MemoryRows = $Rows | Where-Object { $_.WorkingSetMB -as [double] }
$MaxMemory = if ($MemoryRows) { [math]::Round((($MemoryRows | Measure-Object WorkingSetMB -Maximum).Maximum), 1) } else { $null }
$Breaches = @($Rows | Where-Object { $_.Status -eq "MEMORY_LIMIT_EXCEEDED" })
$LogPath = Join-Path $ServerRoot "logs/server-console.log"
$LogText = if (Test-Path $LogPath) { Get-Content $LogPath -Raw } else { "" }
$CriticalErrors = @([regex]::Matches($LogText, "(?im)(ModLoadingException|Errors during loading|Exception in server tick loop|OutOfMemoryError)") | ForEach-Object { $_.Value } | Select-Object -Unique)
$Status = if ($Breaches.Count -eq 0 -and $CriticalErrors.Count -eq 0) { "PASS" } else { "FAIL" }
$Report = [ordered]@{
    generatedAt = (Get-Date).ToUniversalTime().ToString("o")
    status = $Status
    maxWorkingSetMb = $MaxMemory
    memoryBreaches = $Breaches.Count
    criticalErrors = $CriticalErrors
    metricsFile = $MetricsPath
}
$Report | ConvertTo-Json -Depth 5 | Set-Content $ReportJson -Encoding utf8
@(
    "# Mods-TestSpace test report",
    "",
    "- Status: **$Status**",
    "- Maximum working set: **$MaxMemory MB**",
    "- Memory breaches: **$($Breaches.Count)**",
    "- Critical errors: **$($CriticalErrors.Count)**",
    "",
    "Los detalles de memoria estan en server/logs/metrics.csv."
) | Set-Content $ReportMd -Encoding utf8
Write-Host "Reporte generado: $ReportMd"
