@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
set "arch=%~1"
if /i "%arch%"=="x64" goto valid
if /i "%arch%"=="x86" goto valid
echo Usage: run.cmd x64^|x86 [case-name]
exit /b 2

:valid
set "exe=%~dp0%arch%\render.exe"
if not exist "%exe%" exit /b 2
set "out=graphics-%arch%"
if exist "%out%" (
    echo Use a fresh private working directory. "%out%" already exists.
    exit /b 2
)
mkdir "%out%" || exit /b 2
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
for %%m in (inventory gdi dc hwnd-default hwnd-retain hwnd-software hwnd-hardware dxgi-hardware dxgi-warp dxgi11-hardware dxgi11-warp) do call :case %%m

:done
echo Logs in "%CD%\%out%"
echo See "%out%\exits.txt" for per-case results.
exit /b 0

:case
echo Running %~1. With focus in the test window, press V both, T text only, C marker only, N neither, U uncertain.
"%exe%" "%~1" > "%out%\%~1.txt" 2>&1
set "result=%ERRORLEVEL%"
>>"%out%\exits.txt" echo %~1 exit=%result%
echo %~1 exit=%result%
exit /b 0
