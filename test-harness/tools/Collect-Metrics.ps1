[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][int]$ProcessId,
    [Parameter(Mandatory=$true)][string]$OutputPath,
    [int]$MemoryLimitMb = 3584,
    [int]$IntervalSeconds = 5,
    [switch]$AllowChunkGeneration,
    [int]$MaxDurationMinutes = 0
)

$ErrorActionPreference = "Stop"
$Root = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
if (-not $Root) { throw "No existe el proceso inicial $ProcessId." }

function Get-JavaChildProcess([int]$RootId) {
    $all = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)
    $ids = New-Object System.Collections.Generic.List[int]
    $ids.Add($RootId)
    $changed = $true
    while ($changed) {
        $changed = $false
        foreach ($item in $all) {
            if ($ids.Contains([int]$item.ParentProcessId) -and -not $ids.Contains([int]$item.ProcessId)) {
                $ids.Add([int]$item.ProcessId)
                $changed = $true
            }
        }
    }
    $candidates = @($ids | ForEach-Object { Get-Process -Id $_ -ErrorAction SilentlyContinue } | Where-Object { $_.ProcessName -match "^java" })
    if ($candidates.Count -gt 0) {
        return $candidates | Sort-Object WorkingSet64 -Descending | Select-Object -First 1
    }
    return Get-Process -Id $RootId -ErrorAction SilentlyContinue
}

New-Item -ItemType Directory -Force -Path (Split-Path $OutputPath -Parent) | Out-Null
"Timestamp,ProcessId,ProcessName,WorkingSetMB,PrivateMemoryMB,CPUSeconds,MemoryLimitMB,Status" | Set-Content $OutputPath -Encoding utf8
$Deadline = if ($MaxDurationMinutes -gt 0) { (Get-Date).AddMinutes($MaxDurationMinutes) } else { $null }

while ($true) {
    $Process = Get-JavaChildProcess -RootId $ProcessId
    if (-not $Process) { break }
    $WorkingSet = [math]::Round($Process.WorkingSet64 / 1MB, 1)
    $PrivateMemory = [math]::Round($Process.PrivateMemorySize64 / 1MB, 1)
    $CpuSeconds = [math]::Round($Process.TotalProcessorTime.TotalSeconds, 1)
    $Status = if ($WorkingSet -gt $MemoryLimitMb -and -not $AllowChunkGeneration) { "MEMORY_LIMIT_EXCEEDED" } elseif ($WorkingSet -gt $MemoryLimitMb) { "IGNORED_DURING_CHUNK_GENERATION" } else { "OK" }
    $Line = "{0},{1},{2},{3},{4},{5},{6},{7}" -f (Get-Date).ToUniversalTime().ToString("o"),$Process.Id,$Process.ProcessName,$WorkingSet,$PrivateMemory,$CpuSeconds,$MemoryLimitMb,$Status
    Add-Content -Path $OutputPath -Value $Line
    if ($Deadline -and (Get-Date) -ge $Deadline) { break }
    if (-not (Get-Process -Id $ProcessId -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Seconds $IntervalSeconds
}
