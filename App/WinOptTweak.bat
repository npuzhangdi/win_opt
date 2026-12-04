@echo off
setlocal
cd /d "%~dp0"

rem WinOptTweak - Windows activation / update deferral / Office helper
rem Usage:  WinOptTweak.bat [menu|status|activate|office|site|delay|restore|stop|start]

set "SCRIPT=%~dp0WinOptTweak.ps1"
if not exist "%SCRIPT%" (
    echo WinOptTweak.ps1 not found.
    pause
    exit /b 1
)

set "PSEXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PSEXE%" set "PSEXE=pwsh.exe"

if "%~1"=="" (
    "%PSEXE%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Menu
) else (
    "%PSEXE%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
)

if errorlevel 1 pause
endlocal
