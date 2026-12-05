@echo off
setlocal
cd /d "%~dp0"
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter is not on PATH.
  exit /b 1
)
if exist android\app if exist windows\runner if exist ios\Runner goto deps
set "TEMP_PROJECT=%TEMP%\ghiras_scaffold_%RANDOM%_%RANDOM%"
call flutter create --project-name ghiras --org org.ghiras --platforms=android,ios,windows --no-pub "%TEMP_PROJECT%"
if errorlevel 1 exit /b 1
for %%P in (android ios windows) do (
  if not exist "%%P" (
    xcopy "%TEMP_PROJECT%\%%P" "%%P\" /E /I /Q /Y
    if errorlevel 1 exit /b 1
  )
)
rmdir /s /q "%TEMP_PROJECT%"
:deps
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Setup-Launcher.ps1"
if errorlevel 1 exit /b 1
call flutter pub get
exit /b %errorlevel%
