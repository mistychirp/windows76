@echo off
setlocal
if not "%~1"=="96" if not "%~1"=="120" if not "%~1"=="144" if not "%~1"=="192" goto usage
set "dpi=%~1"
set "log=%TEMP%\w76-cross-%dpi%-%RANDOM%.txt"
if exist "%log%" exit /b 2
set "aggregate=0"
> "%log%" echo CROSS-SUITE-BEGIN session=%dpi%
call :probe x64 aware
call :probe x86 aware
if not "%aggregate%"=="0" goto done
call :probe x64 default
call :probe x86 default
:done
>> "%log%" echo CROSS-SUITE-END aggregate=%aggregate%
type "%log%"
echo Saved: "%log%"
exit /b %aggregate%
:probe
"%~dp0%~1\cross-%~2.exe" %~2 %dpi% >> "%log%" 2>&1
set "rc=%ERRORLEVEL%"
>> "%log%" echo PROCESS arch=%~1 requested=%~2 exit=%rc%
if not "%rc%"=="0" set "aggregate=1"
exit /b 0
:usage
echo Usage: run.cmd 96, 120, 144 or 192
exit /b 2
