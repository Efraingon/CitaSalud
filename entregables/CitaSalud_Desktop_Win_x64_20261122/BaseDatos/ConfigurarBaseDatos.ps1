[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Servidor,

    [string]$BaseDatos = 'CitaSaludDB',

    [string]$UsuarioSql,

    [string]$PasswordSql,

    [string]$RutaAplicacion
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RutaAplicacion)) {
    $RutaAplicacion = Join-Path (Split-Path $PSScriptRoot -Parent) 'Aplicacion'
}

$configPath = Join-Path $RutaAplicacion 'appsettings.json'
if (-not (Test-Path -LiteralPath $configPath)) {
    throw "No se encontró la configuración de la aplicación: $configPath"
}

if ([string]::IsNullOrWhiteSpace($Servidor)) {
    throw 'Debe indicar el nombre o la dirección del servidor SQL Server.'
}

if ([string]::IsNullOrWhiteSpace($BaseDatos)) {
    throw 'Debe indicar el nombre de la base de datos.'
}

try {
    $config = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
}
catch {
    throw "No se pudo leer appsettings.json: $($_.Exception.Message)"
}

if ($null -eq $config.ConnectionStrings) {
    $config | Add-Member -MemberType NoteProperty -Name ConnectionStrings -Value ([PSCustomObject]@{})
}

if ($null -eq $config.ConnectionStrings.CitaSaludDB) {
    $config.ConnectionStrings | Add-Member -MemberType NoteProperty -Name CitaSaludDB -Value ''
}

if (-not [string]::IsNullOrWhiteSpace($UsuarioSql)) {
    $connectionString = "Server=$Servidor;Database=$BaseDatos;User Id=$UsuarioSql;Password=$PasswordSql;TrustServerCertificate=True;"
    $authentication = 'SQL Server'
}
else {
    $connectionString = "Server=$Servidor;Database=$BaseDatos;Trusted_Connection=True;TrustServerCertificate=True;"
    $authentication = 'Windows Integrated'
}

$config.ConnectionStrings.CitaSaludDB = $connectionString
$json = $config | ConvertTo-Json -Depth 10
$utf8WithoutBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($configPath, $json, $utf8WithoutBom)

Write-Host 'Configuración de base de datos actualizada.' -ForegroundColor Green
Write-Host "  Servidor:    $Servidor"
Write-Host "  Base de datos: $BaseDatos"
Write-Host "  Autenticación: $authentication"
Write-Host "  Archivo: $configPath"
