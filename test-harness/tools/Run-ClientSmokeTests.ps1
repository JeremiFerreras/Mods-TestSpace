[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$ClientRoot,
    [string]$OutputRoot = $ClientRoot
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null

$logCandidates = @(
    (Join-Path $ClientRoot "logs/latest.log"),
    (Join-Path $ClientRoot "logs/debug.log"),
    (Join-Path $ClientRoot "latest.log")
)
$logPath = $logCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
$crashDir = Join-Path $ClientRoot "crash-reports"
$reportPath = Join-Path $OutputRoot "client-report.json"

$report = [ordered]@{
    status = "NOT_RUN"
    clientRoot = $ClientRoot
    logPath = $null
    crashReports = @()
    checks = [ordered]@{
        menuOrWindow = $false
        clientEnvironment = $false
        noFatalCrash = $false
        noRenderFailure = $false
        noPurpleTexture = $false
        noMixinFailure = $false
    }
    findings = @()
}

if (-not $logPath) {
    $report.findings += "No se encontro latest.log; el cliente no llego a generar un log en la ruta indicada."
    $report | ConvertTo-Json -Depth 6 | Set-Content $reportPath -Encoding utf8
    Write-Output ($report | ConvertTo-Json -Depth 6)
    exit 2
}

$log = Get-Content -LiteralPath $logPath -Raw
$report.logPath = $logPath
$report.checks.clientEnvironment = ($log -match "EnvType.CLIENT|ModLauncher.*CLIENT|Minecraft")
$report.checks.menuOrWindow = ($log -match "Setting user:|Loaded .* mods|OpenGL|GL info|Starting integrated server|Sound engine started")
$report.checks.noFatalCrash = -not ($log -match "Exception in thread|Fatal error|The game crashed|Crash report saved|OutOfMemoryError|NoSuchMethodError|NoClassDefFoundError|ModLoadingException")
$report.checks.noRenderFailure = -not ($log -match "OpenGL error|GL_INVALID|GLFW error|Failed to create.*window|Could not initialize.*renderer|Rendering overlay")
$report.checks.noPurpleTexture = -not ($log -match "missingno|Unable to load texture|Texture .* not found|Unable to load model")
$report.checks.noMixinFailure = -not ($log -match "Mixin apply failed|Mixin transformation failed|Critical injection failure")

if (-not $report.checks.clientEnvironment) { $report.findings += "No se pudo confirmar que el proceso fuera un cliente NeoForge." }
if (-not $report.checks.menuOrWindow) { $report.findings += "No se encontro evidencia de que la ventana/menu haya terminado de inicializar." }
if (-not $report.checks.noFatalCrash) { $report.findings += "El log contiene un crash o error fatal." }
if (-not $report.checks.noRenderFailure) { $report.findings += "El log contiene errores de ventana, OpenGL o renderizado." }
if (-not $report.checks.noPurpleTexture) { $report.findings += "El log contiene fallos de texturas/modelos; revisar posibles texturas moradas." }
if (-not $report.checks.noMixinFailure) { $report.findings += "El log contiene un fallo de aplicacion de Mixins." }

if (Test-Path $crashDir) {
    $report.crashReports = @(Get-ChildItem -LiteralPath $crashDir -Filter "*.txt" -File | Select-Object -ExpandProperty Name)
    if ($report.crashReports.Count -gt 0) {
        $report.findings += "Hay archivos de crash-report en la instancia."
    }
}

$allGood = ($report.checks.Values | Where-Object { $_ -eq $false }).Count -eq 0 -and $report.crashReports.Count -eq 0
$report.status = if ($allGood) { "PASS" } else { "FAIL" }
$report | ConvertTo-Json -Depth 6 | Set-Content $reportPath -Encoding utf8
Write-Output ($report | ConvertTo-Json -Depth 6)

if ($report.status -ne "PASS") { exit 1 }
