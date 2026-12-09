@echo off
setlocal
if "%~1"=="96" goto valid
if "%~1"=="144" goto valid
echo Usage: run.cmd 96 or 144
exit /b 2
:valid
set "log=%TEMP%\w76-dpi-internals-suite-%~1.txt"
if exist "%log%" (
    echo Evidence log already exists: "%log%"
    exit /b 2
)
echo Running Win7 DPI diagnostics. Keep the probe windows unobstructed.
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0run.ps1" %~1 > "%log%" 2>&1
set "rc=%ERRORLEVEL%"
type "%log%"
type "%log%" > COM1
echo Suite exit=%rc%  Log: "%log%"
exit /b %rc%
