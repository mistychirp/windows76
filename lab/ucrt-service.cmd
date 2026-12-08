@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "root=%SystemDrive%\Windows76-UCRT"
set "log=%TEMP%\windows76-ucrt-service.log"
set "package=Package_for_KB2999226~31bf3856ad364e35~amd64~~6.1.1.7"
set "msu=%~dp0Windows6.1-KB2999226-x64.msu"
set "pin=43234d2986ca9b0de75d5183977964d161a8395c3396279ddfc9b20698e5bc34"
call :suite > "%log%" 2>&1
set "rc=%errorlevel%"
if exist "%root%\" copy /y "%log%" "%root%\phase-%rc%.log" > nul
type "%log%"
mode COM1: BAUD=115200 PARITY=N DATA=8 STOP=1 > nul
if errorlevel 1 exit /b 2
type "%log%" > COM1
if errorlevel 1 exit /b 2
if "%rc%"=="42" "%SystemRoot%\System32\shutdown.exe" /r /t 5
exit /b %rc%

:suite
fltmc > nul 2>&1
if errorlevel 1 (
    echo Open native Command Prompt as administrator and run optical run.cmd.
    goto failed
)
ver
ver | findstr /l /c:"6.1.7601" > nul
if errorlevel 1 goto failed
if /i not "%PROCESSOR_ARCHITECTURE%"=="AMD64" goto failed
set "boot="
for /f "tokens=2 delims==" %%T in ('wmic os get LastBootUpTime /value') do for /f "delims=" %%B in ("%%T") do set "boot=%%B"
if not defined boot goto failed
echo boot=%boot%
if not exist "%root%\" (
    mkdir "%root%"
    if errorlevel 1 goto failed
)
if exist "%root%\attempted.txt" goto post

call :inventory before
if errorlevel 1 goto failed
findstr /i /c:"KB2999226" "%root%\before-packages.txt" > nul
if not errorlevel 1 (
    echo KB2999226 already appears in the pre-install package inventory.
    goto failed
)
certutil -hashfile "%msu%" SHA256 > "%root%\msu-sha256.txt"
if errorlevel 1 goto failed
set "hash="
for /f "usebackq skip=1 delims=" %%H in ("%root%\msu-sha256.txt") do if not defined hash set "hash=%%H"
if not defined hash goto failed
set "hash=%hash: =%"
if /i not "%hash%"=="%pin%" (
    echo Optical MSU SHA-256 mismatch.
    goto failed
)
echo msu_sha256=%hash%
call :probes stock
if errorlevel 1 goto failed
>"%root%\attempted.txt" echo(%boot%
if errorlevel 1 goto failed
echo W76UCRT-WUSA-START
start "" /wait "%SystemRoot%\System32\wusa.exe" "%msu%" /quiet /norestart
set "wusa_rc=%errorlevel%"
echo wusa_exit=%wusa_rc%
if not "%wusa_rc%"=="0" if not "%wusa_rc%"=="3010" goto failed
>"%root%\wusa-success.txt" echo(%wusa_rc%
if errorlevel 1 goto failed
echo W76UCRT-REBOOT-REQUEST
exit /b 42

:post
if not exist "%root%\wusa-success.txt" (
    echo An earlier attempt did not record successful WUSA completion.
    goto failed
)
set "before_boot="
set /p before_boot=<"%root%\attempted.txt"
if not defined before_boot goto failed
if "%before_boot%"=="%boot%" (
    echo The current boot matches the installation boot.
    goto failed
)
call :inventory after
if errorlevel 1 goto failed
dism /online /english /get-packageinfo /packagename:%package% > "%root%\after-kb2999226.txt" 2>&1
if errorlevel 1 goto failed
type "%root%\after-kb2999226.txt"
findstr /r /c:"^State *: Installed *$" "%root%\after-kb2999226.txt" > nul
if errorlevel 1 goto failed
copy /y "%SystemRoot%\Logs\CBS\CBS.log" "%root%\after-CBS.log" > nul
if errorlevel 1 echo Live CBS copy unavailable; collect the file from the cold overlay.
call :probes installed
if errorlevel 1 goto failed
echo W76UCRT-END aggregate=0
echo W76UCRT-SUITE-END aggregate=0
exit /b 0

:probes
for %%A in (x64 x86) do (
    "%~dp0%%A\probe.exe" %~1
    if errorlevel 1 exit /b 1
    "%~dp0%%A\legacy.exe"
    if errorlevel 1 exit /b 1
    echo W76UCRT-LEGACY phase=%~1 arch=%%A PASS
)
exit /b 0

:inventory
dism /online /english /get-packages /format:table > "%root%\%~1-packages.txt" 2>&1
if errorlevel 1 exit /b 1
wmic qfe list brief > "%root%\%~1-qfe.txt" 2>&1
if errorlevel 1 exit /b 1
wevtutil qe Setup /rd:true /c:30 /f:text > "%root%\%~1-setup.txt" 2>&1
if errorlevel 1 exit /b 1
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" > nul 2>&1
if not errorlevel 1 (
    echo CBS reboot pending during %~1 inventory.
    exit /b 1
)
echo %~1 inventories captured; CBS reboot not pending.
exit /b 0

:failed
echo W76UCRT-END aggregate=1
exit /b 1
