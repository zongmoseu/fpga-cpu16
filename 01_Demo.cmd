@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0tools\menu.ps1" %*
if errorlevel 1 pause
