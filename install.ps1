#Requires -Version 5.1
<#
.SYNOPSIS
    Junto Hub installer - downloads and installs apps from the junto-hub catalog.

.DESCRIPTION
    Interactive by default: shows a numbered menu and installs the apps you pick.
    Also supports -App / -All / -List / -Uninstall for scripting.

.EXAMPLE
    irm https://raw.githubusercontent.com/junto-1/junto-hub/main/install.ps1 | iex

.EXAMPLE
    .\install.ps1 -App medalla,memory-cleaner
    .\install.ps1 -List
    .\install.ps1 -Uninstall medalla
    .\install.ps1 -List -CatalogPath .\catalog.json   # local testing
#>
[CmdletBinding()]
param(
    [string]$App,
    [switch]$All,
    [switch]$List,
    [string]$Uninstall,
    [string]$CatalogPath
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

$CatalogUrl       = 'https://raw.githubusercontent.com/junto-1/junto-hub/main/catalog.json'
$InstallRoot      = Join-Path $env:LOCALAPPDATA 'JuntoHub'
$StartMenuDir     = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\JuntoHub'

# ---------------------------------------------------------------- catalog
function Get-Catalog {
    if ($CatalogPath) {
        return Get-Content -LiteralPath $CatalogPath -Raw | ConvertFrom-Json
    }
    return Invoke-RestMethod -Uri $CatalogUrl -UseBasicParsing
}

function Find-App([string]$id) {
    return $script:catalog.apps | Where-Object { $_.id -ieq $id } | Select-Object -First 1
}

function Resolve-Apps([string[]]$ids) {
    $out = @()
    foreach ($id in $ids) {
        $id = $id.Trim()
        if (-not $id) { continue }
        $app = Find-App $id
        if (-not $app) {
            $valid = ($script:catalog.apps | ForEach-Object { $_.id }) -join ', '
            throw "app desconocida '$id' - disponibles: $valid"
        }
        $out += $app
    }
    return $out
}

# ---------------------------------------------------------------- helpers
function New-AppShortcut([string]$target, [string]$name) {
    New-Item -ItemType Directory -Force -Path $StartMenuDir | Out-Null
    $lnk = Join-Path $StartMenuDir ($name + '.lnk')
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    $sc.TargetPath = $target
    $sc.WorkingDirectory = Split-Path -Parent $target
    $sc.IconLocation = $target
    $sc.Save()
    return $lnk
}

function Install-App($app) {
    $dest = Join-Path $InstallRoot $app.id
    $zip  = Join-Path $env:TEMP ("juntohub-" + $app.id + "-" + [guid]::NewGuid().ToString('N') + ".zip")
    try {
        Write-Host "-> $($app.name) v$($app.version)" -ForegroundColor Cyan
        Write-Host "   descargando $($app.asset) ..."
        Invoke-WebRequest -Uri $app.download_url -OutFile $zip -UseBasicParsing

        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        Write-Host "   extrayendo en $dest"
        Expand-Archive -LiteralPath $zip -DestinationPath $dest -Force

        $exePath = Join-Path $dest ($app.exe -replace '/', '\')
        if (Test-Path -LiteralPath $exePath) {
            $lnk = New-AppShortcut $exePath $app.name
            Write-Host "   acceso directo: $lnk" -ForegroundColor DarkGray
        } else {
            Write-Warning "$($app.name): no se encontro $($app.exe) dentro del zip - instalado sin acceso directo."
        }
        Write-Host "   OK -> $dest" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Host "   ERROR instalando $($app.name): $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
    finally {
        Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
    }
}

function Uninstall-App($app) {
    $dest = Join-Path $InstallRoot $app.id
    $lnk  = Join-Path $StartMenuDir ($app.name + '.lnk')
    $removed = $false
    if (Test-Path -LiteralPath $dest) {
        Remove-Item -LiteralPath $dest -Recurse -Force
        $removed = $true
    }
    if (Test-Path -LiteralPath $lnk) {
        Remove-Item -LiteralPath $lnk -Force
        $removed = $true
    }
    if ($removed) {
        Write-Host "$($app.name): desinstalado." -ForegroundColor Green
    } else {
        Write-Host "$($app.name): no estaba instalado." -ForegroundColor DarkGray
    }
}

function Show-Menu {
    Write-Host ""
    Write-Host "  Junto Hub - selecciona apps para instalar`n" -ForegroundColor White
    for ($i = 0; $i -lt $script:catalog.apps.Count; $i++) {
        $a = $script:catalog.apps[$i]
        Write-Host ("  [{0}] {1}  v{2}" -f ($i + 1), $a.name, $a.version) -ForegroundColor Cyan
        Write-Host ("      {0}" -f $a.tagline) -ForegroundColor DarkGray
        Write-Host ("      {0}" -f $a.description) -ForegroundColor Gray
        Write-Host ""
    }
    Write-Host "  Escribe numeros separados por coma (ej. 1,3), 'all', o 'q' para salir.`n"
    $sel = (Read-Host "  Seleccion >").Trim().ToLowerInvariant()
    if ($sel -eq 'q' -or $sel -eq 'quit' -or $sel -eq 'exit') { return @() }
    if ($sel -eq 'all' -or $sel -eq '*') { return @($script:catalog.apps) }

    $picked = @()
    foreach ($tok in ($sel -split ',')) {
        $tok = $tok.Trim()
        if ($tok -match '^\d+$') {
            $n = [int]$tok
            if ($n -ge 1 -and $n -le $script:catalog.apps.Count) {
                $picked += $script:catalog.apps[$n - 1]
            } else {
                Write-Host "  opcion invalida: $tok" -ForegroundColor Red
            }
        } else {
            Write-Host "  opcion invalida: '$tok'" -ForegroundColor Red
        }
    }
    return $picked
}

# ------------------------------------------------------------------- main
try {
    $script:catalog = Get-Catalog
} catch {
    Write-Host "No se pudo cargar el catalogo: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

if ($List) {
    $script:catalog.apps | ForEach-Object {
        [PSCustomObject]@{
            Id      = $_.id
            Name    = $_.name
            Version = $_.version
            Repo    = $_.repo
            Desc    = $_.tagline
        }
    } | Format-Table -AutoSize
    exit 0
}

$targets = @()
if ($Uninstall) {
    $targets = Resolve-Apps ($Uninstall -split ',')
    foreach ($a in $targets) { Uninstall-App $a }
    exit 0
}

if ($App) {
    $targets = Resolve-Apps ($App -split ',')
} elseif ($All) {
    $targets = @($script:catalog.apps)
} else {
    $targets = Show-Menu
}

if ($targets.Count -eq 0) { exit 0 }

Write-Host ""
$ok = 0; $fail = 0
foreach ($a in $targets) {
    if (Install-App $a) { $ok++ } else { $fail++ }
}

Write-Host ""
if ($fail -eq 0) {
    Write-Host "Listo: $ok app(s) instaladas en $InstallRoot" -ForegroundColor Green
} else {
    Write-Host "Hecho con errores: $ok ok, $fail fallidas." -ForegroundColor Yellow
}
Write-Host "Codigo fuente completo en Patreon: $($script:catalog.patreon_url)" -ForegroundColor DarkGray
exit $(if ($fail -gt 0) { 1 } else { 0 })
