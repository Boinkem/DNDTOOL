@echo off
REM Campaign Manager Launcher
REM Bypasses PowerShell execution policy for this script only

cd /d "%~dp0"

if not exist "Campaign-Manager.ps1" (
    echo ERROR: Campaign-Manager.ps1 not found in current directory
    echo Make sure this launcher is in the same folder as the manager script.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Campaign-Manager.ps1"

if %ERRORLEVEL% neq 0 (
    echo.
    echo Campaign Manager exited with error code: %ERRORLEVEL%
    pause
)