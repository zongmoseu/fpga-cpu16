@echo off
setlocal
echo This simulates the COE and builds a NEW bitstream. It does not program the board.
if "%~1"=="" (
    powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action practice-bit
) else (
    powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action practice-bit -Coe "%~1"
)
if errorlevel 1 goto finish
echo Use the results\board_top.bit in the run folder above.
:finish
pause
