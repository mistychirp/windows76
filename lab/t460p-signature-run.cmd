@echo off
setlocal
set "ERRORLEVEL="
set "ps=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
"%ps%" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0bootstrap.ps1"
set "rc=%ERRORLEVEL%"
echo Bootstrap exit: %rc%
exit /b %rc%
