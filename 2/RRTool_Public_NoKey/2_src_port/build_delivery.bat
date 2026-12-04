@echo off
setlocal
rem Delivery build: version forced, verbose logs compiled out, package copied to
rem distrib. See BUILD.md, section "Logging profiles".
rem
rem RR_VERSION skips git describe in build_port.bat; bump it every delivery.
rem RR_DELIVERY=1 adds /DRR_DELIVERY=1 to the compile lines, which turns elog,
rem dlog and hklogf into no-ops. status.log, wv2_error.log and robrun_runtime
rem stay on.
cd /d "%~dp0"

set "DELIV_VER=v1.0-2026-12-03-r5"
set "RR_VERSION=%DELIV_VER%"
set "RR_DELIVERY=1"
echo [delivery] version=%RR_VERSION% flags=RR_DELIVERY=%RR_DELIVERY% flagset=[%RR_DELIVERY%]
set "RR_VERSION"
set "RR_DELIVERY"

call "%~dp0build_port.bat"
if errorlevel 1 goto fail
call "%~dp0build_aio.bat"
if errorlevel 1 goto fail

echo [delivery] copying ..\1_run to ..\distrib\%RR_VERSION%
if exist "..\distrib\%RR_VERSION%" rmdir /s /q "..\distrib\%RR_VERSION%"
mkdir "..\distrib\%RR_VERSION%" || goto fail
robocopy "..\1_run" "..\distrib\%RR_VERSION%" /E /XD "..\1_run\payload" /NFL /NDL /NJH /NJS /NP | find /v "" >nul
if errorlevel 8 goto fail

rem the package manifest is relative to its own folder, so it is rebuilt there
del /q "..\distrib\%RR_VERSION%\MANIFESTE.sha256" 2>nul
for %%F in (RobRunPort.exe RobRunAIO.exe WebView2Loader.dll _wl.txt CHANGELOG.md) do call :mf "%%F"
echo.
echo DELIVERY_OK  -^>  distrib\%RR_VERSION%
exit /b 0

:mf
set "H="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "..\distrib\%RR_VERSION%\%~1" SHA256 2^>nul') do if not defined H set "H=%%h"
set "H=%H: =%"
>> "..\distrib\%RR_VERSION%\MANIFESTE.sha256" echo %H%  %~1
exit /b 0

:fail
echo DELIVERY_FAIL
exit /b 1
