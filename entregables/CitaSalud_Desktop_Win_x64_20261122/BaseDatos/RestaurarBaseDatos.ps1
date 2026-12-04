[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Servidor,

    [string]$BaseDatos = 'CitaSaludDB',

    [string]$BackupPath,

    [switch]$Reemplazar
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($BackupPath)) {
    $BackupPath = Join-Path $PSScriptRoot 'CitaSaludDB_Entregable_20261122.bak'
}

function Invoke-SqlCmd {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Query,

        [string]$Database = 'master',

        [switch]$Quiet
    )

    $arguments = @('-S', $Servidor, '-d', $Database, '-E', '-C', '-b', '-Q', "SET NOCOUNT ON;`r`n$Query")
    if ($Quiet) {
        $arguments += @('-h', '-1', '-W')
    }

    $output = & sqlcmd @arguments
    if ($LASTEXITCODE -ne 0) {
        if ($null -ne $output) {
            $output | Out-Host
        }
        throw "sqlcmd devolvió el código $LASTEXITCODE al consultar $Database."
    }

    return $output
}

if (-not (Get-Command sqlcmd -ErrorAction SilentlyContinue)) {
    throw 'No se encontró sqlcmd. Instale SQL Server Express y SQL Server Command Line Utilities, o restaure el .bak mediante SQL Server Management Studio.'
}

if (-not (Test-Path -LiteralPath $BackupPath)) {
    throw "No se encontró el respaldo: $BackupPath"
}

$escapedDatabase = $BaseDatos.Replace("'", "''")
$existsResult = Invoke-SqlCmd -Database master -Quiet -Query "IF DB_ID(N'$escapedDatabase') IS NULL SELECT 0 ELSE SELECT 1;"
$databaseExists = ([string]($existsResult | Select-Object -Last 1)).Trim() -eq '1'

if ($databaseExists -and -not $Reemplazar) {
    Write-Host "La base '$BaseDatos' ya existe en '$Servidor'." -ForegroundColor Yellow
    $answer = Read-Host 'Escriba SI para reemplazarla con el respaldo de la entrega (se perderán sus cambios actuales)'
    if ($answer -ne 'SI') {
        Write-Host 'Restauración cancelada. No se modificó la base existente.' -ForegroundColor Yellow
        exit 2
    }
}

$defaultDataPathResult = Invoke-SqlCmd -Database master -Quiet -Query "SELECT CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS nvarchar(4000));"
$defaultLogPathResult = Invoke-SqlCmd -Database master -Quiet -Query "SELECT CAST(SERVERPROPERTY('InstanceDefaultLogPath') AS nvarchar(4000));"
$defaultDataPath = ([string]($defaultDataPathResult | Select-Object -Last 1)).Trim()
$defaultLogPath = ([string]($defaultLogPathResult | Select-Object -Last 1)).Trim()

if ([string]::IsNullOrWhiteSpace($defaultDataPath) -or [string]::IsNullOrWhiteSpace($defaultLogPath)) {
    throw 'No se pudieron determinar las rutas de datos de SQL Server.'
}

# SQL Server 2017 no expone InstanceDefaultBackupPath. En ese caso la carpeta
# BACKUP es una hermana de DATA dentro de la instancia.
$defaultBackupPathResult = Invoke-SqlCmd -Database master -Quiet -Query "SELECT CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS nvarchar(4000));"
$defaultBackupPath = ([string]($defaultBackupPathResult | Select-Object -Last 1)).Trim()
if ([string]::IsNullOrWhiteSpace($defaultBackupPath) -or $defaultBackupPath.Equals('NULL', [System.StringComparison]::OrdinalIgnoreCase)) {
    $defaultBackupPath = Join-Path (Split-Path $defaultDataPath -Parent) 'Backup'
}

$sqlReadableBackup = Join-Path $defaultBackupPath ([System.IO.Path]::GetFileName($BackupPath))
try {
    if (-not (Test-Path -LiteralPath $defaultBackupPath)) {
        New-Item -ItemType Directory -Path $defaultBackupPath -Force | Out-Null
    }

    Copy-Item -LiteralPath $BackupPath -Destination $sqlReadableBackup -Force
}
catch {
    Write-Host "No se pudo copiar el respaldo a la ruta interna de SQL Server: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host 'Se intentará restaurar desde la ruta original. Ejecute el instalador como administrador si SQL Server no puede leerla.' -ForegroundColor Yellow
    $sqlReadableBackup = (Resolve-Path -LiteralPath $BackupPath).Path
}

$escapedBackupPath = $sqlReadableBackup.Replace("'", "''")
$escapedDataTarget = (Join-Path $defaultDataPath "$BaseDatos.mdf").Replace("'", "''")
$escapedLogTarget = (Join-Path $defaultLogPath "${BaseDatos}_log.ldf").Replace("'", "''")
$escapedRestoreDatabase = $BaseDatos.Replace(']', ']]')

$restoreSql = @"
RESTORE DATABASE [$escapedRestoreDatabase]
FROM DISK = N'$escapedBackupPath'
WITH
    MOVE N'CitaSaludDB' TO N'$escapedDataTarget',
    MOVE N'CitaSaludDB_log' TO N'$escapedLogTarget',
    REPLACE,
    CHECKSUM,
    RECOVERY,
    STATS = 5;
"@

Write-Host "Restaurando '$BaseDatos' desde el respaldo de la entrega..." -ForegroundColor Cyan
Invoke-SqlCmd -Database master -Query $restoreSql | Out-Host

$verification = @(Invoke-SqlCmd -Database $BaseDatos -Quiet -Query "SELECT COUNT(*) FROM dbo.Doctores; SELECT COUNT(*) FROM dbo.Consultas; SELECT COUNT(*) FROM dbo.Usuarios;")
if ($verification.Count -lt 3) {
    throw 'La restauracion finalizo, pero la verificacion no devolvio los conteos esperados.'
}

$doctorCount = ([string]$verification[0]).Trim()
$consultationCount = ([string]$verification[1]).Trim()
$userCount = ([string]$verification[2]).Trim()

Write-Host 'Restauración completada correctamente.' -ForegroundColor Green
Write-Host "  Doctores: $doctorCount"
Write-Host "  Consultas: $consultationCount"
Write-Host "  Usuarios: $userCount"
Write-Host "  Respaldo conservado en SQL Server: $sqlReadableBackup"
