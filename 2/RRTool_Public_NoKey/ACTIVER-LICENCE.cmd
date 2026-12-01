@echo off
cd /d "%~dp0"
title Activation licence Dreww
if not exist "%~dp0ACTIVER-LICENCE.ps1" ( echo [ECHEC] script absent & pause & exit /b 1 )
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ACTIVER-LICENCE.ps1"
if errorlevel 1 ( echo. & echo Activation interrompue. & pause & exit /b 1 )
pause
