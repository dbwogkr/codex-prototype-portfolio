@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0openbot-connect.ps1"
if errorlevel 1 pause
