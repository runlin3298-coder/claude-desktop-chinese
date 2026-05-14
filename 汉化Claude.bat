@echo off
chcp 65001 >nul
title Claude Desktop Chinese Localization

:: Check admin
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"
echo ==============================
echo Claude Desktop Chinese Patch
echo ==============================
echo.
echo This will:
echo  1. Auto-detect Claude installation
echo  2. Backup original language files
echo  3. Deploy Chinese language pack
echo  4. Restart Claude
echo.
echo Press any key to start, or close window to cancel...
pause >nul

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
if %errorLevel% neq 0 (
    echo.
    echo Patch encountered an error. Check messages above.
) else (
    echo.
    echo Patch completed!
)

echo.
echo Press any key to exit...
pause >nul
