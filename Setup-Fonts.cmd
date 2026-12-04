@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Setup-Fonts.ps1"
exit /b %errorlevel%
