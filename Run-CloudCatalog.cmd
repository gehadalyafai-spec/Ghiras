@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Run-CloudCatalog.ps1" "%~1" "%~2"
exit /b %errorlevel%
