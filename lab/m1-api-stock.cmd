@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-m1-api-stock.txt"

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
echo M1-STOCK-BEGIN
for %%A in (x64 x86) do (
    call :case %%A native 0
    call :case %%A missing 0
    call :case %%A wow64 3
    call :case %%A dpi 3
)
echo M1-STOCK-END aggregate=%failed%
exit /b %failed%

:case
echo case_begin=%~1/%~2 expected_exit=%~3
"%~dp0api-%~1.exe" %~2
set "actual=%errorlevel%"
echo case_end=%~1/%~2 actual_exit=%actual%
if not "%actual%"=="%~3" set "failed=1"
exit /b 0
