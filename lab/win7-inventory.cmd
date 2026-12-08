@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "log=%TEMP%\windows76-m0.txt"

call :inventory > "%log%" 2>&1
type "%log%"
mode COM1: BAUD=115200 PARITY=N DATA=8 STOP=1 > nul
if errorlevel 1 exit /b 1
type "%log%" > COM1
exit /b %errorlevel%

:inventory
echo M0-BEGIN
wmic os get Caption,Version,BuildNumber,OSArchitecture,ServicePackMajorVersion /value | more
wmic qfe get HotFixID /format:table | more
dism /online /Get-Packages /Format:Table
echo dism_exit=%errorlevel%
wmic path Win32_VideoController get Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution /value | more
reg query "HKCU\Control Panel\Desktop" /v LogPixels
powershell -NoLogo -NoProfile -Command "Add-Type -Name Display -Namespace Win76 -MemberDefinition '[System.Runtime.InteropServices.DllImport(\"dwmapi.dll\")] public static extern int DwmIsCompositionEnabled(out int enabled);'; $enabled=0; $result=[Win76.Display]::DwmIsCompositionEnabled([ref]$enabled); 'dwm_hresult={0} dwm_enabled={1}' -f $result,$enabled"
call :probe "%~dp0probe-x64.exe" x64
call :probe "%~dp0probe-x86.exe" x86
echo M0-END
exit /b

:probe
echo probe_%2_begin
"%~1"
echo probe_%2_exit=%errorlevel%
exit /b
