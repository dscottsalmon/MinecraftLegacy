@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0InstallGame.ps1"
set "rc=%errorlevel%"
if not "%rc%"=="0" pause
exit /b %rc%
