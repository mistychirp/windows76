@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-m210b.txt"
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
set "scratch=%TEMP%\windows76-m210b"
mkdir "%scratch%" || exit /b 1
"%~dp0runner.exe" "%scratch%"
set "rc=%errorlevel%"
echo W76PYCONTROL-SUITE-END aggregate=%rc%
exit /b %rc%
