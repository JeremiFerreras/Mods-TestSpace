[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")),
    [string]$PrismLauncher = $env:PRISM_LAUNCHER_EXE,
    [string]$InstanceId = $env:PRISM_INSTANCE_ID
)

$ErrorActionPreference = "Stop"
$HarnessRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ClientRoot = Join-Path $HarnessRoot "runtime/client"
$BuildScript = Join-Path $PSScriptRoot "Build-TestEnvironment.ps1"

if (-not (Test-Path (Join-Path $ClientRoot "mods"))) {
    & $BuildScript -RepoRoot $RepoRoot
}

$Notes = @"
Cliente preparado para Minecraft 1.21.1 + NeoForge.
Carpeta de mods: $ClientRoot/mods

Para lanzamiento automatico configura las variables:
PRISM_LAUNCHER_EXE = C:\Ruta\prismlauncher.exe
PRISM_INSTANCE_ID = nombre-o-id-de-la-instancia

La instancia de Prism debe usar NeoForge 1.21.1 y apuntar a esta carpeta de mods.
"@
Set-Content -Path (Join-Path $ClientRoot "launcher-notes.txt") -Value $Notes -Encoding utf8

if ([string]::IsNullOrWhiteSpace($PrismLauncher) -or -not (Test-Path $PrismLauncher)) {
    Write-Warning "No se encontro Prism Launcher. El entorno grafico quedo preparado, pero no se inicio automaticamente."
    Write-Host "Abre $ClientRoot y configura una instancia NeoForge 1.21.1."
    exit 0
}
if ([string]::IsNullOrWhiteSpace($InstanceId)) {
    throw "Falta -InstanceId o la variable PRISM_INSTANCE_ID."
}

Start-Process -FilePath $PrismLauncher -ArgumentList @("-l", $InstanceId)
Write-Host "Cliente grafico solicitado a Prism Launcher."
