@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
set "arch=%~1"
if /i "%arch%"=="x64" goto valid
if /i "%arch%"=="x86" goto valid
echo Usage: run.cmd x64^|x86 [case-name^|selftest]
exit /b 2

:valid
set "exe=%~dp0%arch%\present.exe"
if not exist "%exe%" exit /b 2
set "out=presentation-%arch%"
if /i "%~2"=="selftest" set "out=presentation-exit-check-%arch%"
if exist "%out%" (
    echo Use a fresh working directory. "%out%" already exists.
    exit /b 2
)
mkdir "%out%" || exit /b 2
if /i "%~2"=="selftest" goto selftest

(
    ver
    certutil -hashfile "%exe%" SHA256
    wmic path Win32_VideoController get Name,PNPDeviceID,DriverVersion,DriverDate,AdapterCompatibility,VideoProcessor /format:list
    wmic qfe get HotFixID,Description
) > "%out%\profile.txt" 2>&1

if not "%~2"=="" (
    call :case "%~2"
    goto done
)
for %%m in (legacy-hardware-direct legacy-hardware-readback legacy-warp-direct legacy-warp-readback modern-hardware-direct modern-hardware-readback modern-warp-direct modern-warp-readback d3d9) do call :case %%m

:done
echo Logs in "%CD%\%out%"
echo See "%out%\exits.txt" for per-case results.
exit /b 0

:case
echo Running %~1. With focus in the test window, press V blue, N no blue, U uncertain.
"%exe%" "%~1" > "%out%\%~1.txt" 2>&1
set "result=%ERRORLEVEL%"
call :record "%~1" "%result%"
exit /b 0

:record
>>"%out%\exits.txt" echo %~1 exit=%~2
echo %~1 exit=%~2
exit /b 0

:selftest
for %%i in (0 1 2 3 4) do call :testexit %%i
>"%out%\expected.txt" (
    for %%i in (0 1 2 3 4) do echo exit-test-%%i exit=%%i
)
fc /b "%out%\expected.txt" "%out%\exits.txt" > "%out%\comparison.txt" 2>&1
set "result=%ERRORLEVEL%"
type "%out%\comparison.txt"
exit /b %result%

:testexit
"%exe%" exit-test %~1
set "result=%ERRORLEVEL%"
call :record "exit-test-%~1" "%result%"
exit /b 0
