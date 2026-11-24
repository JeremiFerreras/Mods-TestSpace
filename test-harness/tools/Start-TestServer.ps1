[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path,
    [switch]$AllowChunkGeneration
)

$ErrorActionPreference = "Stop"
$HarnessRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$RuntimeRoot = Join-Path $HarnessRoot "runtime"
$ServerRoot = Join-Path $RuntimeRoot "server"
$LogRoot = Join-Path $ServerRoot "logs"
$PidPath = Join-Path $RuntimeRoot "server-wrapper.pid"
$ServerLog = Join-Path $LogRoot "server-console.log"
$BuildScript = Join-Path $PSScriptRoot "Build-TestEnvironment.ps1"
$MetricsScript = Join-Path $PSScriptRoot "Collect-Metrics.ps1"

if (-not (Test-Path (Join-Path $ServerRoot "run.bat"))) {
    & $BuildScript -RepoRoot $RepoRoot
}
New-Item -ItemType Directory -Force -Path $LogRoot | Out-Null

$Existing = Get-Content $PidPath -ErrorAction SilentlyContinue
if ($Existing) {
    $ExistingProcess = Get-Process -Id ([int]$Existing) -ErrorAction SilentlyContinue
    if ($ExistingProcess) { throw "Ya existe un servidor de prueba activo con PID $Existing." }
}

$Process = Start-Process -FilePath "cmd.exe" -ArgumentList @("/c", "run.bat", "nogui") -WorkingDirectory $ServerRoot -RedirectStandardOutput $ServerLog -RedirectStandardError (Join-Path $LogRoot "server-stderr.log") -PassThru -WindowStyle Hidden
Set-Content -Path $PidPath -Value $Process.Id -Encoding ascii

$Profile = Get-Content (Join-Path $HarnessRoot "config/test-profile.json") -Raw | ConvertFrom-Json
$MetricsArgs = @("-NoProfile", "-File", $MetricsScript, "-ProcessId", $Process.Id, "-OutputPath", (Join-Path $LogRoot "metrics.csv"), "-MemoryLimitMb", $Profile.memoryAlertMb)
if ($AllowChunkGeneration) { $MetricsArgs += "-AllowChunkGeneration" }
Start-Process -FilePath "pwsh" -ArgumentList $MetricsArgs -WorkingDirectory $HarnessRoot -WindowStyle Hidden | Out-Null

$Deadline = (Get-Date).AddSeconds($Profile.serverStartupTimeoutSeconds)
$Ready = $false
while ((Get-Date) -lt $Deadline) {
    Start-Sleep -Seconds 2
    if (Test-Path $ServerLog) {
        $Text = Get-Content $ServerLog -Raw -ErrorAction SilentlyContinue
        if ($Text -match "Done \(") { $Ready = $true; break }
        if ($Text -match "ModLoadingException|Errors during loading|Exception in server tick loop") {
            throw "El servidor mostro un error critico durante el arranque. Revisa $ServerLog"
        }
    }
    if ($Process.HasExited) { throw "El proceso del servidor termino con codigo $($Process.ExitCode). Revisa $ServerLog" }
}
if (-not $Ready) { throw "El servidor no llego a Done dentro del tiempo permitido." }

Write-Host "Servidor listo. PID wrapper: $($Process.Id)"
Write-Host "Log: $ServerLog"
