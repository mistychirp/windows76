@echo off
setlocal
if not "%~1"=="native" if not "%~1"=="legacy" goto usage
if not "%~2"=="96" if not "%~2"=="144" goto usage
set "provider=%~1"
set "dpi=%~2"
set "log=%TEMP%\w76-layout-%provider%-%dpi%-%RANDOM%.txt"
if exist "%log%" exit /b 2
set "aggregate=0"
> "%log%" echo LAYOUT-SUITE-BEGIN provider=%provider% session=%dpi%
call :probe x64 aware
call :probe x86 aware
if not "%aggregate%"=="0" goto done
call :probe x64 default
call :probe x86 default
:done
>> "%log%" echo LAYOUT-SUITE-END provider=%provider% session=%dpi% aggregate=%aggregate%
type "%log%"
echo Saved: "%log%"
exit /b %aggregate%
:probe
"%~dp0%~1\dpi-layout.exe" %provider% %~2 %dpi% >> "%log%" 2>&1
set "rc=%ERRORLEVEL%"
>> "%log%" echo PROCESS arch=%~1 requested=%~2 exit=%rc%
if not "%rc%"=="0" set "aggregate=1"
exit /b 0
:usage
echo Usage: run.cmd native^|legacy 96^|144
exit /b 2
