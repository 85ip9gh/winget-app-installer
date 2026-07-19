@echo off
REM Double-click launcher for install-apps.ps1
REM Requests admin rights and bypasses the PowerShell execution policy for this one run only.

echo Launching bulk app installer...

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%~dp0install-apps.ps1\"'"

exit /b
