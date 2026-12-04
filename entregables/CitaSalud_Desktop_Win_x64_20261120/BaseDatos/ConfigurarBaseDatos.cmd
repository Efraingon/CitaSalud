@echo off
setlocal EnableExtensions
chcp 65001 >nul
title Configurar base de datos CitaSalud

set "SERVIDOR="
set /p "SERVIDOR=Servidor SQL Server [^.\SQLEXPRESS]: "
if not defined SERVIDOR set "SERVIDOR=.\SQLEXPRESS"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0ConfigurarBaseDatos.ps1" -Servidor "%SERVIDOR%"
if errorlevel 1 (
    echo.
    echo [ERROR] No se pudo actualizar la configuracion.
    pause
    exit /b 1
)

echo.
echo Configuracion finalizada.
pause
endlocal
