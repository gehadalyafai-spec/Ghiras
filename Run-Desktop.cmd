@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Check-WindowsSdk.ps1"
if errorlevel 1 exit /b 1
call Setup-Project.cmd
if errorlevel 1 exit /b 1
call flutter run -d windows
exit /b %errorlevel%
