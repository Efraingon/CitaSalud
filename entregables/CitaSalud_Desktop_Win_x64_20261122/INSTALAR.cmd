@echo off
setlocal EnableExtensions
chcp 65001 >nul
title Instalador CitaSalud Desktop

cd /d "%~dp0"

net session >nul 2>&1
if errorlevel 1 (
    echo Solicitando permisos de administrador para instalar la base de datos...
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo.
echo ============================================================
echo              INSTALADOR CITA SALUD DESKTOP
echo                    Version 1.1.1 - 22/11/2026
echo ============================================================
echo.
echo Requisitos:
echo   - Windows 10/11 x64
echo   - Microsoft Edge WebView2 Runtime
echo   - SQL Server 2019 o posterior (Express es suficiente)
echo   - sqlcmd o SQL Server Management Studio
echo.
echo Se restaurara la base de datos incluida en la entrega.
echo Los datos existentes con el mismo nombre seran reemplazados
echo solo despues de confirmacion.
echo.

where sqlcmd >nul 2>&1
if errorlevel 1 (
    echo [ERROR] No se encontro sqlcmd en el PATH.
    echo Instale SQL Server Command Line Utilities o restaure manualmente
    echo el archivo BaseDatos\CitaSaludDB_Entregable_20261122.bak.
    echo.
    pause
    exit /b 1
)

set "SERVIDOR="
set /p "SERVIDOR=Servidor SQL Server [^.\SQLEXPRESS]: "
if not defined SERVIDOR set "SERVIDOR=.\SQLEXPRESS"

echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0BaseDatos\RestaurarBaseDatos.ps1" -Servidor "%SERVIDOR%"
if errorlevel 1 (
    echo.
    echo [ERROR] No se pudo completar la restauracion.
    pause
    exit /b 1
)

echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0BaseDatos\ConfigurarBaseDatos.ps1" -Servidor "%SERVIDOR%"
if errorlevel 1 (
    echo.
    echo [ERROR] No se pudo actualizar la configuracion de la aplicacion.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo INSTALACION COMPLETADA
echo ============================================================
echo Aplicacion: %~dp0Aplicacion\CitaSalud.Desktop.exe
echo.
echo En el primer inicio se solicitara crear el administrador inicial.
echo No hay usuarios ni contrasenas predeterminadas en la entrega.
echo.
choice /C SN /N /M "Desea iniciar CitaSalud ahora? [S/N]: "
if errorlevel 2 goto :fin
start "" "%~dp0Aplicacion\CitaSalud.Desktop.exe"

:fin
echo.
pause
endlocal
