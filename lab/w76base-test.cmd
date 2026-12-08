@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-w76base.txt"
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
echo W76BASE-SUITE-BEGIN
call :case x64 x86
call :case x86 x64
echo W76BASE-SUITE-END aggregate=%failed%
exit /b %failed%

:case
echo architecture=%~1
"%~dp0%~1\w76-test.exe" "%~dp0%~1\w76base.dll" "%~dp0%~2\w76-test.exe"
set "actual=%errorlevel%"
echo architecture=%~1 exit=%actual%
if not "%actual%"=="0" set "failed=1"
exit /b 0
