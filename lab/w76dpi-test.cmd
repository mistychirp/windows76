@echo off
setlocal
if "%~1"=="96" goto valid
if "%~1"=="144" goto valid
echo Usage: run.cmd 96 or 144
exit /b 2
:valid
set "dpi=%~1"
set "log=%TEMP%\w76dpi-prototype-%dpi%.txt"
set "aggregate=0"
> "%log%" echo W76DPI-SUITE-BEGIN dpi=%dpi%
call :probe x64 unaware x86
call :probe x64 aware x86
call :probe x86 unaware x64
call :probe x86 aware x64
>> "%log%" echo W76DPI-SUITE-END dpi=%dpi% aggregate=%aggregate%
type "%log%"
echo Saved: "%log%"
exit /b %aggregate%
:probe
"%~dp0%~1\w76dpi-test.exe" query %~2 %dpi% "%~dp0%~3\w76dpi-test.exe" >> "%log%" 2>&1
set "rc=%ERRORLEVEL%"
>> "%log%" echo PROCESS arch=%~1 mode=%~2 exit=%rc%
if not "%rc%"=="0" set "aggregate=1"
exit /b 0
