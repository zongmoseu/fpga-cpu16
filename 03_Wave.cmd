@echo off
powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action wave
if errorlevel 1 pause
