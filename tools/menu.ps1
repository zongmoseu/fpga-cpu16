param([string]$Port='COM4')
$ErrorActionPreference='Stop'
Write-Host "CPU16    HX7A75T    $Port    115200 8N1" -ForegroundColor Cyan
Write-Host '0 Sum 1..100           1 (+6)*(+5)        2 (-6)*(+5)       3 (-6)*(-5)'
Write-Host '4 (-31)/5              5 Logic            6 Jumps           7 Mixed'
Write-Host 'R Reset to 00          M Microstep        I Instruction     G Go'
Write-Host 'P Pause                ? Read            :A4 Read M[A4] when halted'
Write-Host 'T Trace LOAD A2        V Verify all       Q Quit'
while($true){
    $key=Read-Host 'CPU16'
    if($null -eq $key -or $key -eq 'Q'){break}
    try {
        if($key -eq 'T'){& "$PSScriptRoot\verify.ps1" -Port $Port -Trace}
        elseif($key -eq 'V'){& "$PSScriptRoot\verify.ps1" -Port $Port}
        elseif($key -match '^(?:[0-7RGMIP?S]|:[A-F0-9]{2})$'){& "$PSScriptRoot\verify.ps1" -Port $Port -Command $key}
        else{Write-Host 'Enter a command above, or Q to exit.'}
    }catch{Write-Host $_.Exception.Message -ForegroundColor Yellow}
}
