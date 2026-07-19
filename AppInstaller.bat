@echo off
REM Double-click launcher for AppInstaller.ps1
REM Elevates to admin (needed for silent installs) and opens the GUI.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"%~dp0AppInstaller.ps1\"'"

exit /b
