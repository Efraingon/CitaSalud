@echo off
setlocal EnableExtensions
chcp 65001 >nul
title Comprobar requisitos CitaSalud

echo.
echo === COMPROBACION DE REQUISITOS ===
echo.

if /I "%PROCESSOR_ARCHITECTURE%"=="AMD64" (
    echo [OK] Windows x64.
) else (
    echo [ADVERTENCIA] Se recomienda Windows x64. Arquitectura actual: %PROCESSOR_ARCHITECTURE%
)

where sqlcmd >nul 2>&1
if errorlevel 1 (
    echo [FALTA] sqlcmd no esta en el PATH. Instale SQL Server Command Line Utilities.
) else (
    echo [OK] sqlcmd esta disponible.
)

reg query "HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" /v pv >nul 2>&1
if not errorlevel 1 goto :webview_ok
reg query "HKLM\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" /v pv >nul 2>&1
if not errorlevel 1 goto :webview_ok
reg query "HKCU\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" /v pv >nul 2>&1
if not errorlevel 1 goto :webview_ok

echo [FALTA] Microsoft Edge WebView2 Runtime no fue detectado.
echo         Descarguelo desde: https://developer.microsoft.com/microsoft-edge/webview2/
goto :webview_done

:webview_ok
echo [OK] Microsoft Edge WebView2 Runtime esta instalado.

:webview_done

sc query MSSQL$SQLEXPRESS >nul 2>&1
if errorlevel 1 (
    echo [ADVERTENCIA] No se detecto el servicio MSSQL$SQLEXPRESS con este nombre.
    echo             Puede estar instalado con otro nombre o como servicio predeterminado.
) else (
    echo [OK] Servicio MSSQL$SQLEXPRESS detectado.
)

if exist "%~dp0Aplicacion\CitaSalud.Desktop.exe" (
    echo [OK] Aplicacion publicada encontrada.
) else (
    echo [FALTA] No se encontro Aplicacion\CitaSalud.Desktop.exe.
)

if exist "%~dp0BaseDatos\CitaSaludDB_Entregable_20261122.bak" (
    echo [OK] Respaldo de base de datos encontrado.
) else (
    echo [FALTA] No se encontro el respaldo de base de datos.
)

if exist "%~dp0BaseDatos\SQL_Actualizar_Usuarios_Autenticacion.sql" (
    echo [OK] Script de actualizacion de usuarios encontrado.
) else (
    echo [FALTA] No se encontro el script de usuarios.
)

if exist "%~dp0BaseDatos\SQL_Verificar_Usuarios_Autenticacion.sql" (
    echo [OK] Script de verificacion de usuarios encontrado.
) else (
    echo [FALTA] No se encontro el script de verificacion de usuarios.
)

echo.
echo La aplicacion es autocontenida: no requiere instalar .NET 9.
echo.
pause
endlocal
