@echo off
setlocal EnableExtensions
chcp 65001 >nul
title Restaurar base de datos CitaSalud

set "SERVIDOR="
set /p "SERVIDOR=Servidor SQL Server [^.\SQLEXPRESS]: "
if not defined SERVIDOR set "SERVIDOR=.\SQLEXPRESS"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0RestaurarBaseDatos.ps1" -Servidor "%SERVIDOR%"
if errorlevel 1 (
    echo.
    echo [ERROR] No se pudo restaurar la base de datos.
    pause
    exit /b 1
)

echo.
echo Restauracion finalizada.
pause
endlocal
