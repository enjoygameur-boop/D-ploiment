@echo off
setlocal
rem Build the all-in-one launcher (RobRunAIO.exe).
rem
rem The launcher embeds the payload files from ..\1_run:
rem   kd2.exe, kernel-mode.sys, RobRunPort.exe, WebView2Loader.dll
rem so rebuild those first if you changed the overlay or the driver.
rem Output: RobRunAIO.exe here, copied to ..\1_run\RobRunAIO.exe.
cd /d "%~dp0"

set "VS="
for %%P in (
    "C:\Program Files\Microsoft Visual Studio\18\Community"
    "C:\Program Files\Microsoft Visual Studio\18\Professional"
    "C:\Program Files\Microsoft Visual Studio\2022\Community"
    "C:\Program Files\Microsoft Visual Studio\2022\Professional"
    "C:\Program Files\Microsoft Visual Studio\2022\Enterprise"
    "C:\Program Files\Microsoft Visual Studio\2022\BuildTools"
) do if not defined VS if exist "%%~P\VC\Auxiliary\Build\vcvars64.bat" set "VS=%%~P"
if not defined VS (
    echo [ERROR] vcvars64.bat not found - install the MSVC C++ workload
    echo         or add your Visual Studio path to the detection list.
    pause
    exit /b 1
)
call "%VS%\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 ( echo VCVARS_FAIL & exit /b 1 )

rem Payload inputs must exist before the resource compiler runs.
for %%F in ("..\1_run\kd2.exe" "..\1_run\kernel-mode.sys" "..\1_run\RobRunPort.exe" "..\1_run\WebView2Loader.dll") do (
    if not exist %%F (
        echo [ERROR] missing payload: %%~F
        pause
        exit /b 1
    )
)

set "CFLAGS=/nologo /O2 /W3 /MT /DUNICODE /D_UNICODE /D_CRT_SECURE_NO_WARNINGS"
if defined RR_DELIVERY set "CFLAGS=%CFLAGS% /DRR_DELIVERY=1"

echo [1/3] resources
rc /nologo /fo aio.res aio_launcher.rc || goto fail
echo [2/3] compile
cl %CFLAGS% /c aio_launcher.c /Fo:aio_launcher.obj || goto fail
cl %CFLAGS% /c licence.c /Fo:licence.obj || goto fail
echo [3/3] link
link /nologo /SUBSYSTEM:WINDOWS /MACHINE:X64 /OUT:RobRunAIO.exe ^
  /MANIFEST:EMBED /MANIFESTINPUT:aio.manifest ^
  /MANIFESTUAC:"level='requireAdministrator' uiAccess='false'" ^
  aio_launcher.obj licence.obj aio.res ^
  user32.lib gdi32.lib advapi32.lib comctl32.lib bcrypt.lib || goto fail

copy /Y RobRunAIO.exe "..\1_run\RobRunAIO.exe" >nul

rem _wl.txt and MANIFESTE.sha256 are build outputs: regenerate them so the
rem package never carries a stale hash. Hashes change on every build because
rem the binaries embed __DATE__ and __TIME__.
echo [4/4] _wl.txt and MANIFESTE.sha256
del /q "..\1_run\_wl.txt.new" "..\1_run\MANIFESTE.sha256.new" 2>nul
for %%F in (kd2.exe kernel-mode.sys RobRunPort.exe WebView2Loader.dll DrewwLoader.exe RobRunAIO.exe) do call :wl "%%F"
move /Y "..\1_run\_wl.txt.new" "..\1_run\_wl.txt" >nul
rem the manifest hashes the fresh _wl.txt, so it is written after the move
for %%F in (RobRunPort.exe RobRunAIO.exe WebView2Loader.dll _wl.txt CHANGELOG.md) do call :mf "%%F"
move /Y "..\1_run\MANIFESTE.sha256.new" "..\1_run\MANIFESTE.sha256" >nul
echo.
echo BUILD_OK  -^>  RobRunAIO.exe  (copied to ..\1_run)
echo Run ..\1_run\RobRunAIO.exe as administrator; it prompts for elevation.
exit /b 0

:wl
set "H="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "..\1_run\%~1" SHA256 2^>nul') do if not defined H set "H=%%h"
set "H=%H: =%"
for %%S in ("..\1_run\%~1") do set "SZ=%%~zS"
>> "..\1_run\_wl.txt.new" echo %~1 %SZ% %H%
exit /b 0

:mf
set "H="
for /f "skip=1 delims=" %%h in ('certutil -hashfile "..\1_run\%~1" SHA256 2^>nul') do if not defined H set "H=%%h"
set "H=%H: =%"
>> "..\1_run\MANIFESTE.sha256.new" echo %H%  %~1
exit /b 0
:fail
echo BUILD_FAIL
exit /b 1

