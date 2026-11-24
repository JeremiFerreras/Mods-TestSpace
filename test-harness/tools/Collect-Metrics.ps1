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
$Parent = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
if (-not $Parent) { throw "No existe el proceso inicial $ProcessId." }
New-Item -ItemType Directory -Force -Path (Split-Path $OutputPath -Parent) | Out-Null
"Timestamp,ProcessId,WorkingSetMB,PrivateMemoryMB,CPUSeconds,MemoryLimitMB,Status" | Set-Content $OutputPath -Encoding utf8
$Deadline = if ($MaxDurationMinutes -gt 0) { (Get-Date).AddMinutes($MaxDurationMinutes) } else { $null }

while ($true) {
    $Process = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    if (-not $Process) { break }
    $WorkingSet = [math]::Round($Process.WorkingSet64 / 1MB, 1)
    $PrivateMemory = [math]::Round($Process.PrivateMemorySize64 / 1MB, 1)
    $CpuSeconds = [math]::Round($Process.TotalProcessorTime.TotalSeconds, 1)
    $Status = if ($WorkingSet -gt $MemoryLimitMb -and -not $AllowChunkGeneration) { "MEMORY_LIMIT_EXCEEDED" } elseif ($WorkingSet -gt $MemoryLimitMb) { "IGNORED_DURING_CHUNK_GENERATION" } else { "OK" }
    $Line = "{0},{1},{2},{3},{4},{5},{6}" -f (Get-Date).ToUniversalTime().ToString("o"),$Process.Id,$WorkingSet,$PrivateMemory,$CpuSeconds,$MemoryLimitMb,$Status
    Add-Content -Path $OutputPath -Value $Line
    if ($Deadline -and (Get-Date) -ge $Deadline) { break }
    Start-Sleep -Seconds $IntervalSeconds
}
