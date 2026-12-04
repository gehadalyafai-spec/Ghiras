@echo off
setlocal
cd /d "%~dp0"
call Setup-Project.cmd
if errorlevel 1 exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Enable-AndroidAudio.ps1"
if errorlevel 1 exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Run-LocalCatalog.ps1" "%~1"
exit /b %errorlevel%
