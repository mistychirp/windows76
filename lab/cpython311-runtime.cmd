@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-cpython311.txt"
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
set "scratch=%TEMP%\windows76-py311"
mkdir "%scratch%" || exit /b 1
pushd "%~dp0" || exit /b 1
runner.exe "%scratch%"
set "failed=%errorlevel%"
popd
echo W76PY311-SUITE-END aggregate=%failed%
exit /b %failed%
