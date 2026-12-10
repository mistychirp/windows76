@echo off
setlocal
set "arm=%~1"
set "app=APP"
set "provider="
if /i "%arm%"=="disabled" goto with_provider
if /i "%arm%"=="absent" goto stage
if /i "%arm%"=="present" goto with_provider
if /i "%arm%"=="rollback" goto rollback
echo Usage: stage.cmd disabled^|absent^|present^|rollback
exit /b 2

:with_provider
set "provider=yes"
goto stage

:rollback
set "app=ROLLBACK"

:stage
set "dest=C:\W76\NppDpi-%arm%"
if exist "%dest%" (
    echo Use a fresh directory. Already exists: "%dest%"
    exit /b 1
)
if not exist "%~dp0%app%\notepad++.exe" exit /b 1
mkdir "%dest%" || exit /b 1
xcopy "%~dp0%app%\*" "%dest%\" /E /I /H /Y >nul || exit /b 1
if defined provider (
    copy /b "%~dp0PROVIDER\w76dpi.dll" "%dest%\w76dpi.dll" >nul || exit /b 1
)
copy /b "%~dp0FIXTURE\input.txt" "%dest%\work.txt" >nul || exit /b 1
echo Staged "%dest%"
exit /b 0
