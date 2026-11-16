@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0local-codex.ps1"
if errorlevel 1 pause
