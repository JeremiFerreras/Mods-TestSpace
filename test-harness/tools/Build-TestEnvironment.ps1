[CmdletBinding()]
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$HarnessRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$ConfigPath = Join-Path $HarnessRoot "config/test-profile.json"
$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$RuntimeRoot = Join-Path $HarnessRoot "runtime"
$ServerRoot = Join-Path $RuntimeRoot "server"
$ClientRoot = Join-Path $RuntimeRoot "client"
$CacheRoot = Join-Path $RuntimeRoot "cache"
$ServerMods = Join-Path $ServerRoot "mods"
$ClientMods = Join-Path $ClientRoot "mods"
$Installer = Join-Path $CacheRoot ("neoforge-" + $Config.neoforgeVersion + "-installer.jar")
$InstallerUrl = "https://maven.neoforged.net/releases/net/neoforged/neoforge/" + $Config.neoforgeVersion + "/neoforge-" + $Config.neoforgeVersion + "-installer.jar"

function Write-Utf8File([string]$Path, [string]$Content) {
    $Parent = Split-Path $Path -Parent
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
    Set-Content -Path $Path -Value $Content -Encoding utf8
}

function Copy-Mods([string]$SourceFolder, [string]$DestinationFolder, [string[]]$ExcludePatterns = @()) {
    if (-not (Test-Path $SourceFolder)) {
        throw "No existe la carpeta de mods: $SourceFolder"
    }
    Get-ChildItem -LiteralPath $SourceFolder -Filter "*.jar" -File | ForEach-Object {
        $Excluded = $false
        foreach ($Pattern in $ExcludePatterns) {
            if ($_.Name -like $Pattern) {
                $Excluded = $true
                break
            }
        }
        if ($Excluded) {
            Write-Host "Excluido del runtime cliente: $($_.Name)"
            return
        }
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $DestinationFolder $_.Name) -Force
    }
}

if ($Force -and (Test-Path $RuntimeRoot)) {
    Get-ChildItem -LiteralPath $RuntimeRoot -Directory | Where-Object { $_.Name -in @("server", "client") } | Remove-Item -Recurse -Force
}

New-Item -ItemType Directory -Force -Path $ServerRoot, $ClientRoot, $CacheRoot, $ServerMods, $ClientMods | Out-Null

$ServerOnlyPath = Join-Path $RepoRoot $Config.folders.serverOnly
$ClientOnlyPath = Join-Path $RepoRoot $Config.folders.clientOnly
$BothPath = Join-Path $RepoRoot $Config.folders.both

Copy-Mods $ServerOnlyPath $ServerMods
Copy-Mods $BothPath $ServerMods
Copy-Mods $ClientOnlyPath $ClientMods
Copy-Mods $BothPath $ClientMods @($Config.clientExcludedMods)

# Connectivity declara Cupboard como dependencia obligatoria del lado cliente.
# El jar existe en la colección actual dentro de la carpeta de servidor; se replica
# en el runtime cliente hasta que la clasificación física de mods se normalice.
Get-ChildItem -LiteralPath $ServerOnlyPath -Filter "cupboard-*.jar" -File | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $ClientMods $_.Name) -Force
}

$DependencyCache = Join-Path $CacheRoot "dependencies"
New-Item -ItemType Directory -Force -Path $DependencyCache | Out-Null
foreach ($Dependency in @($Config.extraDependencies)) {
    $DependencyFile = Join-Path $DependencyCache $Dependency.name
    if (-not (Test-Path $DependencyFile)) {
        Write-Host "Descargando dependencia adicional $($Dependency.name)..."
        Invoke-WebRequest -Uri $Dependency.url -OutFile $DependencyFile
    }
    if ($Dependency.sides -contains "server") {
        Copy-Item -LiteralPath $DependencyFile -Destination (Join-Path $ServerMods $Dependency.name) -Force
    }
    if ($Dependency.sides -contains "client") {
        Copy-Item -LiteralPath $DependencyFile -Destination (Join-Path $ClientMods $Dependency.name) -Force
    }
}

if (-not (Test-Path $Installer)) {
    Write-Host "Descargando NeoForge $($Config.neoforgeVersion)..."
    Invoke-WebRequest -Uri $InstallerUrl -OutFile $Installer
}

if (-not (Test-Path (Join-Path $ServerRoot "run.bat"))) {
    Write-Host "Instalando NeoForge en el entorno del servidor..."
    Push-Location $ServerRoot
    try {
        & java -jar $Installer --installServer
        if ($LASTEXITCODE -ne 0) { throw "El instalador de NeoForge termino con codigo $LASTEXITCODE" }
    } finally {
        Pop-Location
    }
}

$JvmArgs = @(
    "-Xms$($Config.serverXmsMb)M",
    "-Xmx$($Config.serverXmxMb)M",
    "-XX:+UseG1GC",
    "-XX:+ParallelRefProcEnabled",
    "-XX:MaxGCPauseMillis=200",
    "-XX:+HeapDumpOnOutOfMemoryError",
    "-XX:HeapDumpPath=logs",
    "-Xlog:gc*:file=logs/gc.log:time,uptime,level,tags"
) -join [Environment]::NewLine
Write-Utf8File (Join-Path $ServerRoot "user_jvm_args.txt") $JvmArgs
Write-Utf8File (Join-Path $ServerRoot "eula.txt") "eula=true"

$Properties = @(
    "motd=Mods-TestSpace automated test server",
    "gamemode=creative",
    "difficulty=normal",
    "level-name=test-world",
    "view-distance=$($Config.serverViewDistance)",
    "simulation-distance=$($Config.serverSimulationDistance)",
    "max-players=$($Config.serverMaxPlayers)",
    "online-mode=false",
    "enable-command-block=true",
    "sync-chunk-writes=false"
) -join [Environment]::NewLine
Write-Utf8File (Join-Path $ServerRoot "server.properties") $Properties

$Environment = [ordered]@{
    createdAt = (Get-Date).ToUniversalTime().ToString("o")
    minecraftVersion = $Config.minecraftVersion
    neoforgeVersion = $Config.neoforgeVersion
    serverXmxMb = $Config.serverXmxMb
    memoryAlertMb = $Config.memoryAlertMb
    serverMods = (Get-ChildItem $ServerMods -Filter "*.jar" -File | Select-Object -ExpandProperty Name)
    clientMods = (Get-ChildItem $ClientMods -Filter "*.jar" -File | Select-Object -ExpandProperty Name)
}
Write-Utf8File (Join-Path $RuntimeRoot "test-environment.json") ($Environment | ConvertTo-Json -Depth 5)

Write-Host "Entorno preparado."
Write-Host "Servidor: $ServerRoot"
Write-Host "Cliente:  $ClientRoot"
Write-Host "Mods servidor: $($Environment.serverMods.Count)"
Write-Host "Mods cliente:  $($Environment.clientMods.Count)"
