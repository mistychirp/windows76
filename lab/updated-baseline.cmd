@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "root=%SystemDrive%\Windows76-Updated"
set "log=%TEMP%\windows76-updated-baseline.txt"
call :suite > "%log%" 2>&1
set "rc=%errorlevel%"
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
    echo FAIL: run in a native administrator Command Prompt through normal UAC.
    goto failed
)
ver
ver | findstr /l /c:"6.1.7601" > nul
if errorlevel 1 goto failed
if /i not "%PROCESSOR_ARCHITECTURE%"=="AMD64" goto failed
set "boot="
for /f "tokens=2 delims==" %%T in ('wmic os get LastBootUpTime /value') do for /f "delims=" %%B in ("%%T") do set "boot=%%B"
if not defined boot goto failed
echo BOOT %boot%
if not exist "%root%\" (
    mkdir "%root%"
    if errorlevel 1 goto failed
)
if not exist "%root%\before.ok" (
    powershell.exe -NoProfile -NonInteractive -Command "$disk=Get-WmiObject Win32_LogicalDisk -Filter ('DeviceID='''+$env:SystemDrive+''''); Write-Output ('Guest free bytes: '+$disk.FreeSpace); if (!$disk -or $disk.FreeSpace -lt 4GB) { exit 1 }"
    if errorlevel 1 goto failed
    call :inventory before
    if errorlevel 1 goto failed
    >"%root%\before.ok" echo(%boot%
    if errorlevel 1 goto failed
)
for /f "usebackq skip=1 tokens=1-3 delims=," %%K in ("%~dp0sequence.csv") do (
    call :stage %%K %%L %%M
    if errorlevel 42 goto reboot
    if errorlevel 1 goto failed
)
call :inventory after
if errorlevel 1 goto failed
for /f "usebackq skip=1 tokens=1-2 delims=," %%K in ("%~dp0sequence.csv") do (
    call :package %%K %%L final
    if errorlevel 1 goto failed
)
call :ucrt_probe
if errorlevel 1 goto failed
for %%A in (x64 x86) do (
    "%~dp0%%A\legacy.exe"
    if errorlevel 1 goto failed
    echo LEGACY %%A PASS
    "%~dp0%%A\loader.exe"
    if errorlevel 1 goto failed
)
powershell.exe -NoProfile -NonInteractive -Command "foreach ($dir in 'System32','SysWOW64') { foreach ($file in 'ntdll.dll','kernel32.dll','kernelbase.dll','apisetschema.dll','ucrtbase.dll','d3d11.dll','dxgi.dll') { $p=Join-Path $env:SystemRoot ($dir+'\'+$file); if (!(Test-Path -LiteralPath $p)) { exit 1 }; $v=[Diagnostics.FileVersionInfo]::GetVersionInfo($p); Write-Output ($dir+'/'+$file+' '+$v.FileVersion) } }" > "%root%\versions.txt"
if errorlevel 1 goto failed
type "%root%\versions.txt"
echo W76UPDATED-SUITE-END aggregate=0
exit /b 0

:stage
if exist "%root%\%~1.ok" exit /b 0
if exist "%root%\%~1.skip" exit /b 0
if exist "%root%\%~1.attempt" goto verify_reboot
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" > nul 2>&1
if not errorlevel 1 exit /b 1
if "%~1"=="KB2999226" (
    call :ucrt_probe
    if errorlevel 11 exit /b 1
    if not errorlevel 10 (
        >"%root%\KB2999226.skip" echo UCRT resolved on both architectures before the standalone package.
        if errorlevel 1 exit /b 1
        echo KB2999226 SKIPPED: UCRT already resolves on both architectures.
        exit /b 0
    )
)
set "msu=%~dp0%~1.msu"
if not exist "%msu%" exit /b 1
certutil -hashfile "%msu%" SHA256 > "%root%\%~1.sha256"
if errorlevel 1 exit /b 1
set "hash="
for /f "usebackq skip=1 delims=" %%H in ("%root%\%~1.sha256") do if not defined hash set "hash=%%H"
if not defined hash exit /b 1
set "hash=%hash: =%"
if /i not "%hash%"=="%~3" exit /b 1
call :package %1 %2 before
echo WUSA_BEGIN %~1 boot=%boot% sha256=%hash%
>"%root%\%~1.attempt" echo(%boot%
if errorlevel 1 exit /b 1
start "" /wait "%SystemRoot%\System32\wusa.exe" "%msu%" /quiet /norestart
set "wusa_rc=%errorlevel%"
echo WUSA_END %~1 exit=%wusa_rc%
>"%root%\%~1.wusa" echo(%wusa_rc%
if errorlevel 1 exit /b 1
if not "%wusa_rc%"=="0" if not "%wusa_rc%"=="3010" exit /b 1
exit /b 42

:verify_reboot
set "wusa_rc="
set /p wusa_rc=<"%root%\%~1.wusa"
if not "%wusa_rc%"=="0" if not "%wusa_rc%"=="3010" (
    echo FAIL %~1: earlier WUSA attempt has no accepted exit status.
    exit /b 1
)
set "oldboot="
set /p oldboot=<"%root%\%~1.attempt"
if not defined oldboot exit /b 1
if "%oldboot%"=="%boot%" exit /b 42
call :inventory after-%1
if errorlevel 1 exit /b 1
call :package %1 %2 installed
if errorlevel 1 exit /b 1
>"%root%\%~1.ok" echo(%boot%
if errorlevel 1 exit /b 1
echo CONFIRMED %~1 boot=%boot%
exit /b 0

:package
dism /online /english /get-packageinfo /packagename:%~2 > "%root%\%~1-%~3.txt" 2>&1
set "dism_rc=%errorlevel%"
echo DISM %~1 %~3 exit=%dism_rc% identity=%~2
findstr /r /c:"^State *:" "%root%\%~1-%~3.txt"
if "%~3"=="before" exit /b %dism_rc%
if "%~3"=="final" if exist "%root%\%~1.skip" exit /b 0
if not "%dism_rc%"=="0" exit /b 1
findstr /r /c:"^State *: Installed *$" "%root%\%~1-%~3.txt" > nul
if not errorlevel 1 exit /b 0
if "%~3"=="final" if exist "%root%\%~1.ok" (
    findstr /r /c:"^State *: Superseded *$" "%root%\%~1-%~3.txt" > nul
    if not errorlevel 1 exit /b 0
)
exit /b 1

:ucrt_probe
"%~dp0x64\loader.exe" ucrt
set "ucrt64=%errorlevel%"
"%~dp0x86\loader.exe" ucrt
set "ucrt86=%errorlevel%"
echo UCRT availability x64=%ucrt64% x86=%ucrt86%
if "%ucrt64%/%ucrt86%"=="0/0" exit /b 0
if "%ucrt64%/%ucrt86%"=="10/10" exit /b 10
exit /b 11

:inventory
dism /online /english /get-packages /format:table > "%root%\%~1-packages.txt" 2>&1
if errorlevel 1 exit /b 1
wmic qfe list brief > "%root%\%~1-qfe.txt" 2>&1
if errorlevel 1 exit /b 1
wevtutil qe Setup /rd:true /c:30 /f:text > "%root%\%~1-setup.txt" 2>&1
if errorlevel 1 exit /b 1
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" > nul 2>&1
if not errorlevel 1 exit /b 1
echo INVENTORY %~1 CBS reboot clear
exit /b 0

:reboot
echo W76UPDATED-REBOOT boot=%boot%
exit /b 42

:failed
echo W76UPDATED-SUITE-END aggregate=1
exit /b 1
