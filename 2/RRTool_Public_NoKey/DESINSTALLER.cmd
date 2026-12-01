@echo off
cd /d "%~dp0"
title Desinstallation Dreww
if not exist "%~dp0DESINSTALLER.ps1" ( echo [ECHEC] script absent & pause & exit /b 1 )
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0DESINSTALLER.ps1"
if errorlevel 1 ( echo. & echo Desinstallation interrompue. & pause & exit /b 1 )
pause
