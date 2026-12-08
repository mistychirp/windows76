@echo off
setlocal
set "log=%TEMP%\windows76-ucrt-stock.log"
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
set "failed=0"
"%~dp0x64\probe.exe" stock
if errorlevel 1 set "failed=1"
"%~dp0x86\probe.exe" stock
if errorlevel 1 set "failed=1"
echo W76UCRT-END aggregate=%failed%
exit /b %failed%
