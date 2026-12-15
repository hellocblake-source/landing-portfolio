@echo off
rem Double-click this file for the FIRST publish to GitHub Pages.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish.ps1"
echo.
pause
