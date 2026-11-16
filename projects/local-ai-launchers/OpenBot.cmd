@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start.ps1" -App "OpenBot"
if errorlevel 1 pause
