@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-pathcch-contract.txt"
call :suite > "%log%" 2>&1
set "suite_rc=%errorlevel%"
type "%log%"
mode COM1: BAUD=115200 PARITY=N DATA=8 STOP=1 > nul
if errorlevel 1 exit /b 2
type "%log%" > COM1
if errorlevel 1 exit /b 2
exit /b %suite_rc%

:suite
set "failed=0"
echo W76CONTRACT-SUITE-BEGIN
ver
call :case x64
call :case x86
echo W76CONTRACT-SUITE-END aggregate=%failed%
exit /b %failed%

:case
pushd "%~dp0%~1"
if errorlevel 1 (
    set "failed=1"
    exit /b 1
)
runner.exe
set "actual=%errorlevel%"
popd
echo architecture=%~1 runner_exit=%actual%
if not "%actual%"=="0" set "failed=1"
exit /b 0
