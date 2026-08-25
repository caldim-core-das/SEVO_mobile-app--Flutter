@echo off
setlocal
cd /d "%~dp0"

echo Running CalServices Mobile Project Zip Script...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0zip_project.ps1" %*
exit /b %ERRORLEVEL%
