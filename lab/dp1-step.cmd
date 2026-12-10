@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
set "step=%~1"
set "out=C:\W76-DP1-02"
set "engine=%LOCALAPPDATA%\Windows76\Tools\UpdateEngine-0.1.1\w76update.exe"
set "package=%~dp0w76dpi-0.1.0-amd64.w76pkg"
set "pin=a7079e5ad813015eceb9875db86e92b7de475cb288748372efb7136c0e3f94c7"
set "args="
if /i "%step%"=="before" set "args=status"
if /i "%step%"=="adopt" set "args=adopt 2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4"
if /i "%step%"=="inspect" goto inspect
if /i "%step%"=="install" goto install
if /i "%step%"=="reinstall" goto install
if /i "%step%"=="opt-in" set "args=launch --opt-in"
if /i "%step%"=="fallback" set "args=launch --fallback"
if /i "%step%"=="rollback" set "args=rollback"
if /i "%step%"=="after" set "args=status"
if /i "%step%"=="rolled-back" set "args=status"
if /i "%step%"=="recover" set "args=recover"
if /i "%step%"=="reinstalled" set "args=status"
if not defined args exit /b 2
goto run
:inspect
set args=inspect "%package%" %pin%
goto run
:install
set args=install "%package%" %pin%
:run
if not exist "%engine%" exit /b 2
if not exist "%out%" (
    mkdir "%out%" || exit /b 2
)
if exist "%out%\%step%.exit.txt" exit /b 2
if exist "%out%\%step%.txt" (
    echo Receipt exists. Preserve it; select a new reviewed run directory for a repeat.
    exit /b 2
)
"%engine%" %args% > "%out%\%step%.txt" 2>&1
set "result=%ERRORLEVEL%"
>"%out%\%step%.exit.txt" echo %result%
type "%out%\%step%.txt"
echo Exit=%result%
exit /b %result%
