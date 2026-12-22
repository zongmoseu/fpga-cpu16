@echo off
setlocal
echo This replaces the current HX7A75T FPGA configuration by JTAG. No flash write.
powershell.exe -NoProfile -File "%~dp0tools\lab.ps1" -Action program
if errorlevel 1 goto end
powershell.exe -NoProfile -File "%~dp0tools\verify.ps1" %*
:end
pause
