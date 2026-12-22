@echo off
setlocal
if "%~1"=="" (
    echo Drag your HX7A75T board_top.bit onto this file for volatile JTAG download.
    goto end
)
echo Replacing the current FPGA configuration. No flash write.
powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action program -Bit "%~1"
:end
pause
