@echo off
setlocal EnableExtensions DisableDelayedExpansion
if "%~1"=="96" goto valid
if "%~1"=="144" goto valid
echo Usage: D:\run.cmd 96 or 144
exit /b 2
:valid
set "dpi=%~1"
set "log=%TEMP%\w76-dpi-%dpi%.txt"
call :suite > "%log%" 2>&1
set "rc=%errorlevel%"
type "%log%"
mode COM1: BAUD=115200 PARITY=N DATA=8 STOP=1 > nul
if errorlevel 1 exit /b 2
type "%log%" > COM1
if errorlevel 1 exit /b 2
exit /b %rc%

:suite
ver
set "PATH=%SystemRoot%\system32"
set "failed=0"
for %%a in (x64 x86) do (
    for %%m in (unaware aware) do (
        "%~dp0%%a\dpi.exe" %%m %dpi%
        if errorlevel 1 set "failed=1"
    )
)
echo W76DPI-SUITE-END dpi=%dpi% aggregate=%failed%
exit /b %failed%
