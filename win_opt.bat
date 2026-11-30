@echo off
rem Launch the PowerShell version of the toolkit (win_opt.ps1).
rem ASCII only - safe under any console code page.
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0win_opt.ps1"
if errorlevel 1 pause
