# No Python or serial library needed. In normal mode the suite ends on sum 1..100.
param([string]$Port="COM4",[string]$Command="",[switch]$Trace)
$ErrorActionPreference="Stop"
$sp=[System.IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
$sp.ReadTimeout=1200
$sp.WriteTimeout=1200
function Read-CpuSnapshot([string]$send) {
    if ($send) { $sp.Write($send) }
    Start-Sleep -Milliseconds 25
    $sp.Write("?")
    $line=$sp.ReadLine().Trim()
    if($line -notmatch '^C016[0-9A-F]{36}$'){throw "Invalid FPGA frame: $line"}
    $status=[Convert]::ToInt32($line.Substring(4,2),16)
    $v=[ordered]@{raw=$line; program=$status -band 7; halted=($status -band 64) -ne 0;
        fault=($status -band 128) -ne 0; running=($status -band 32) -ne 0;
        pc=$line.Substring(6,2);ir=$line.Substring(8,2);mar=$line.Substring(10,2);
        car=$line.Substring(12,2);mbr=$line.Substring(14,4);br=$line.Substring(18,4);
        acc=$line.Substring(22,4);mr=$line.Substring(26,4);dr=$line.Substring(30,4);
        ram=$line.Substring(34,4);addr=$line.Substring(38,2)}
    return [PSCustomObject]$v
}
function Assert-CpuValue($condition,[string]$message) {
    if(-not $condition){throw "FPGA check failed: $message"}
}
try {
    $sp.Open()
    $sp.DiscardInBuffer()
if ($Trace) {
        # R, two instructions, then exactly eight microsteps through LOAD A2.
        $v=Read-CpuSnapshot 'R'
        $v=Read-CpuSnapshot 'I'
        $v=Read-CpuSnapshot 'I'
        $expected=@('00','01','02','10','11','12','13','14','00')
        'Step,CAR,PC,IR,MAR,MBR,BR,ACC,Raw'
        for($i=0;$i -lt 9;$i++){
            if($i -gt 0){$v=Read-CpuSnapshot 'M'}
            Assert-CpuValue ($v.car -eq $expected[$i] -and !$v.running -and !$v.fault) "CAR at step $i"
            "$i,$($v.car),$($v.pc),$($v.ir),$($v.mar),$($v.mbr),$($v.br),$($v.acc),$($v.raw)"
        }
        Assert-CpuValue ($v.acc -eq '0064' -and $v.pc -eq '03' -and $v.mar -eq '03') "LOAD A2"
        $v=Read-CpuSnapshot 'G'
        Assert-CpuValue ($v.ram -eq '13BA' -and $v.halted) "sum after stepping"
        return
    }
    if ($Command) {
        if($Command -notmatch '^(?:[0-7RGMIP?S]|:[A-F0-9]{2})$'){throw 'Use 0..7 / R G M I P ? S / :HH'}
        if($Command -eq '?'){$Command=''}
        Read-CpuSnapshot $Command.ToUpperInvariant() | Format-List
        return
    }
    Write-Output ("{0}  {1} 115200 8N1" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss K"),$Port)
    $v=Read-CpuSnapshot 'R'
    Assert-CpuValue (!$v.halted -and !$v.running -and $v.pc -eq "00" -and $v.car -eq "00") "reset"
    Write-Output "RESET $($v.raw)"
    $v=Read-CpuSnapshot 'M'
    Assert-CpuValue ($v.car -eq "01" -and !$v.running) "one microinstruction"
    Write-Output "MICRO $($v.raw)"
    $v=Read-CpuSnapshot 'I'
    Assert-CpuValue ($v.pc -eq "01" -and $v.ir -eq "02" -and $v.car -eq "00" -and !$v.running) "finish LOAD"
    Write-Output "INSTR $($v.raw)"
    $v=Read-CpuSnapshot 'G'
    Assert-CpuValue ($v.halted -and $v.ram -eq "13BA") "resume"
    Write-Output "GO    $($v.raw)"
     $answers=@("FFFF00000000","001E00000000","FFE2FFFF0000","001E00000000","FFFA0000FFFF","800200000000","600D00000000","005AFFFF0002")
    $pcs=@("0B","12","22","32","42","5B","6C","81")
    foreach($n in 0..7){
        $v=Read-CpuSnapshot "$n"
        Write-Output "RUN $n PC=$($v.pc) ACC=$($v.acc) MR=$($v.mr) DR=$($v.dr) RAM[$($v.addr)]=$($v.ram) RAW=$($v.raw)"
        Assert-CpuValue ($v.program -eq $n -and $v.halted -and !$v.fault -and !$v.running -and $v.car -eq "30" -and $v.pc -eq $pcs[$n] -and $v.ir -eq "07") "halt $n"
        Assert-CpuValue (($v.acc+$v.mr+$v.dr) -eq $answers[$n]) "registers $n"
        if($n -eq 0){Assert-CpuValue ($v.addr -eq 'A4' -and $v.ram -eq '13BA') "sum"}
    }
    $mem=[ordered]@{A3="FFFF";A4="13BA";D0="00F0";D1="00F5";D2="8003";D3="4001";D4="8002";D5="FFC4";D6="FF88";D7="005A"}
    foreach($a in $mem.Keys){
        $v=Read-CpuSnapshot (":"+$a)
        Write-Output "READ M[$a]=$($v.ram) RAW=$($v.raw)"
        Assert-CpuValue ($v.addr -eq $a -and $v.ram -eq $mem[$a]) "RAM $a"
    }
    $v=Read-CpuSnapshot '0'
    Assert-CpuValue ($v.ram -eq '13BA' -and $v.halted) "return to sum"
    Write-Output "BOARD_READBACK_PASS programs=8 memory_checks=10 final=A4:13BA"
} finally {
    if($sp.IsOpen){$sp.Close()}
    $sp.Dispose()
}

