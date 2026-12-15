@echo off
rem Double-click this file to publish changes to GitHub Pages after publish.bat was run once.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update.ps1"
echo.
pause
