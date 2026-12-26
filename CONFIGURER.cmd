@echo off
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0scripts\Launcher.ps1" -Action Configure
if errorlevel 1 pause
