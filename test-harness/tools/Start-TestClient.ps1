[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")),
    [string]$PrismLauncher = $env:PRISM_LAUNCHER_EXE,
    [string]$PrismRoot = $env:PRISM_LAUNCHER_ROOT,
    [string]$InstanceId = $env:PRISM_INSTANCE_ID,
    [string]$JoinServer = "",
    [int]$WaitSeconds = 45,
    [switch]$PrepareOnly
)

$ErrorActionPreference = "Stop"
$HarnessRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ClientRoot = Join-Path $HarnessRoot "runtime/client"
$BuildScript = Join-Path $PSScriptRoot "Build-TestEnvironment.ps1"
$SmokeScript = Join-Path $PSScriptRoot "Run-ClientSmokeTests.ps1"

if (-not (Test-Path (Join-Path $ClientRoot "mods"))) {
    & $BuildScript -RepoRoot $RepoRoot
}

$Notes = @"
Cliente preparado para Minecraft 1.21.1 + NeoForge.
Carpeta de staging: $ClientRoot/mods

Para lanzamiento automatico configura:
PRISM_LAUNCHER_EXE  = C:\Ruta\prismlauncher.exe
PRISM_LAUNCHER_ROOT = C:\Ruta\PrismLauncher
PRISM_INSTANCE_ID   = nombre-de-la-instancia

La instancia debe usar NeoForge 1.21.1. El script sincroniza los mods
del staging a <PrismRoot>/instances/<InstanceId>/minecraft/mods cuando
se proporciona PRISM_LAUNCHER_ROOT.
"@
Set-Content -Path (Join-Path $ClientRoot "launcher-notes.txt") -Value $Notes -Encoding utf8

if ([string]::IsNullOrWhiteSpace($PrismLauncher) -or -not (Test-Path $PrismLauncher)) {
    Write-Warning "No se encontro Prism Launcher. El entorno grafico quedo preparado, pero no se inicio automaticamente."
    Write-Host "Staging de mods: $ClientRoot"
    exit 0
}
if ([string]::IsNullOrWhiteSpace($InstanceId)) {
    throw "Falta -InstanceId o la variable PRISM_INSTANCE_ID."
}

$InstanceMinecraft = $null
if (-not [string]::IsNullOrWhiteSpace($PrismRoot)) {
    $InstanceMinecraft = Join-Path $PrismRoot ("instances/{0}/minecraft" -f $InstanceId)
    New-Item -ItemType Directory -Force -Path (Join-Path $InstanceMinecraft "mods") | Out-Null
    Get-ChildItem -LiteralPath (Join-Path $ClientRoot "mods") -Filter "*.jar" -File | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $InstanceMinecraft "mods" $_.Name) -Force
    }
    Write-Host "Mods sincronizados en: $InstanceMinecraft/mods"
}

$Args = @("-l", $InstanceId, "--offline", "ModsTestClient")
if (-not [string]::IsNullOrWhiteSpace($JoinServer)) {
    $Args += @("-s", $JoinServer)
}
if ($PrepareOnly) {
    Write-Host "Cliente preparado; se omitio el lanzamiento por -PrepareOnly."
    exit 0
}

$Process = Start-Process -FilePath $PrismLauncher -ArgumentList $Args -PassThru
Write-Host "Cliente grafico solicitado a Prism Launcher. PID: $($Process.Id)"
Start-Sleep -Seconds $WaitSeconds

if ($InstanceMinecraft -and (Test-Path $InstanceMinecraft)) {
    & $SmokeScript -ClientRoot $InstanceMinecraft -OutputRoot $ClientRoot
}
