@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1" -App "GenOffice"
if errorlevel 1 pause
