@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
set "out=C:\W76-M53-DP1-01"
set "profile=%LOCALAPPDATA%\Windows76\M53\fx128-dp1-01"
set "exe=%~dp0firefox\firefox.exe"
if defined __COMPAT_LAYER (
    echo STOP: inherited compatibility layer must be reviewed.
    exit /b 2
)
if exist "%out%" exit /b 2
if exist "%profile%" exit /b 2
if not exist "%exe%" exit /b 2
if not exist "%~dp0m53-browser-workload.html" exit /b 2
mkdir "%out%" || exit /b 2
mkdir "%profile%" || exit /b 2
set "W76_NPP_DPI="
>"%out%\invocation.txt" echo arm=unlayered-DP1 profile="%profile%" exe="%exe%"
>>"%out%\invocation.txt" echo arguments=-no-remote -profile PROFILE WORKLOAD; sandbox unchanged; no network required
ver >"%out%\os.txt"
certutil -hashfile "%exe%" SHA256 >"%out%\firefox-hash.txt" 2>&1
if errorlevel 1 exit /b 2
certutil -hashfile "%~dp0firefox\xul.dll" SHA256 >"%out%\xul-hash.txt" 2>&1
if errorlevel 1 exit /b 2
certutil -hashfile "%~dp0m53-browser-workload.html" SHA256 >"%out%\workload-hash.txt" 2>&1
if errorlevel 1 exit /b 2
"%exe%" -no-remote -profile "%profile%" "%~dp0m53-browser-workload.html" >"%out%\launch.txt" 2>&1
set "result=%ERRORLEVEL%"
>"%out%\launch.exit.txt" echo %result%
echo Launch exit=%result%. This alone is NOT workload PASS.
echo Record dialog, child process, workload and normal closure observations separately.
exit /b %result%
