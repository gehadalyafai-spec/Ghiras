@echo off
setlocal
cd /d "%~dp0"
call Setup-Project.cmd
if errorlevel 1 exit /b 1
call flutter analyze
if errorlevel 1 exit /b 1
call flutter test
exit /b %errorlevel%
