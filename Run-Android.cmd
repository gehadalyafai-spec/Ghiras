@echo off
setlocal
cd /d "%~dp0"
if "%~1"=="" (
  call flutter devices
  echo Usage: Run-Android.cmd ANDROID_DEVICE_ID
  exit /b 1
)
call Setup-Project.cmd
if errorlevel 1 exit /b 1
call flutter run -d "%~1"
exit /b %errorlevel%
