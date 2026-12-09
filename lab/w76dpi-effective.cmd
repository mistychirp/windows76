@echo off
setlocal
if "%~1"=="96" goto valid
if "%~1"=="120" goto valid
if "%~1"=="144" goto valid
if "%~1"=="192" goto valid
echo Usage: run.cmd 96, 120, 144 or 192
exit /b 2
:valid
set "dpi=%~1"
set "log=%TEMP%\w76-effective-%dpi%-%RANDOM%.txt"
if exist "%log%" exit /b 2
> "%log%" echo DIAG-SUITE-BEGIN scale=%dpi%
set "aggregate=0"
call :invoke x64 witness aware x86
call :invoke x86 witness aware x64
if not "%aggregate%"=="0" goto done
call :invoke x64 observe default x86
call :invoke x64 observe aware x86
call :invoke x86 observe default x64
call :invoke x86 observe aware x64
:done
>> "%log%" echo DIAG-SUITE-END scale=%dpi% aggregate=%aggregate%
type "%log%"
echo Saved: "%log%"
exit /b %aggregate%
:invoke
"%~dp0%~1\w76dpi-effective.exe" %~2 %~3 %dpi% "%~dp0%~4\w76dpi-effective.exe" >> "%log%" 2>&1
set "rc=%ERRORLEVEL%"
>> "%log%" echo PROCESS arch=%~1 operation=%~2 requested=%~3 exit=%rc%
if not "%rc%"=="0" set "aggregate=1"
exit /b 0
