@echo off
echo Simulate coe\practice.coe or drag a different .coe onto this file.
if "%~1"=="" (
    powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action practice
) else (
    powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action practice -Coe "%~1"
)
pause
