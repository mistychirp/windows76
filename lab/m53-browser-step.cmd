@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
set "arm=%~1"
if /i "%arm%"=="layered" goto valid
if /i "%arm%"=="deactivated" goto valid
exit /b 2
:valid
set "out=C:\W76-M53-VxKex-01\browser-%arm%"
set "profile=%LOCALAPPDATA%\Windows76\M53\fx128-%arm%-01"
if defined __COMPAT_LAYER exit /b 2
if exist "%out%" exit /b 2
if exist "%profile%" exit /b 2
if not exist "D:\M53\firefox\firefox.exe" exit /b 2
mkdir "%out%" || exit /b 2
mkdir "%profile%" || exit /b 2
set "W76_NPP_DPI="
>"%out%\invocation.txt" echo arm=%arm% profile="%profile%" exe="D:\M53\firefox\firefox.exe"
>>"%out%\invocation.txt" echo No sandbox/security options changed; no broad child propagation requested.
"D:\M53\firefox\firefox.exe" -no-remote -profile "%profile%" "D:\M53\m53-browser-workload.html" >"%out%\launch.txt" 2>&1
set "result=%ERRORLEVEL%"
>"%out%\launch.exit.txt" echo %result%
echo Exit=%result%. Capture actual window/workload/child processes; exit alone is not PASS.
exit /b %result%
