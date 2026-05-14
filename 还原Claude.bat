@echo off
chcp 65001 >nul
title Claude Desktop Chinese Restore

:: Check admin
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo Requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

cd /d "%~dp0"
echo ==============================
echo Claude Desktop Chinese Restore
echo ==============================
echo.
echo This will restore Claude to its pre-patch state.
echo Press any key to restore, or close window to cancel...
pause >nul

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore.ps1"
if %errorLevel% neq 0 (
    echo.
    echo Restore encountered an error.
)

echo.
echo Press any key to exit...
pause >nul
