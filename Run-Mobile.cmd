@echo off
setlocal
cd /d "%~dp0"
call Setup-Project.cmd
if errorlevel 1 exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Enable-AndroidAudio.ps1"
if errorlevel 1 exit /b 1
if "%~1"=="" (
  call flutter run --dart-define=GHIRAS_BACKGROUND_AUDIO=true
) else (
  call flutter run -d "%~1" --dart-define=GHIRAS_BACKGROUND_AUDIO=true
)
exit /b %errorlevel%
