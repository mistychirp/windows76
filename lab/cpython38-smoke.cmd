@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-cpython38.txt"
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
call :case x64 64
if errorlevel 1 set "failed=1"
call :case x86 32
if errorlevel 1 set "failed=1"
echo W76PY38-SUITE-END aggregate=%failed%
exit /b %failed%

:case
echo architecture=%~1
"%~dp0%~1\legacy.exe"
set "legacy=%errorlevel%"
echo architecture=%~1 legacy_exit=%legacy%
mkdir "%TEMP%\windows76-py38-%~1" || exit /b 1
pushd "%TEMP%\windows76-py38-%~1" || exit /b 1
"%~dp0%~1\python\python.exe" --version
set "version=%errorlevel%"
echo architecture=%~1 version_exit=%version%
"%~dp0%~1\python\python.exe" -B "%~dp0smoke.py" %~2
set "actual=%errorlevel%"
echo architecture=%~1 workload_exit=%actual%
popd
if not "%legacy%/%version%/%actual%"=="0/0/0" exit /b 1
exit /b 0
