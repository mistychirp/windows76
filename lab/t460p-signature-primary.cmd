@echo off
setlocal
set "ERRORLEVEL="
set "ps=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
"%ps%" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0bootstrap.ps1" -RunPrimary
set "rc=%ERRORLEVEL%"
echo Primary bootstrap exit: %rc%
exit /b %rc%
