# Use only after loading the bitstream generated with limits.coe.
param([string]$Port="COM4")
$ErrorActionPreference="Stop"
$sp=[System.IO.Ports.SerialPort]::new($Port,115200,[IO.Ports.Parity]::None,8,[IO.Ports.StopBits]::One)
$sp.ReadTimeout=1200
$sp.WriteTimeout=1200
$answers=@("800000000000","000040000000","800000000000","8000C0000000","800000000000","400000000000","7FFF00000000","000000000000")
try{
    $sp.Open()
    $sp.DiscardInBuffer()
    Write-Output ("{0}  {1} 115200 8N1" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss K"),$Port)
    foreach($n in 0..7){
        $sp.Write("$n")
        Start-Sleep -Milliseconds 25
        $sp.Write("?")
        $line=$sp.ReadLine().Trim()
        if($line -notmatch '^C016[0-9A-F]{36}$'){throw "Bad frame $line"}
        $status=[Convert]::ToInt32($line.Substring(4,2),16)
        $fault=($status -band 128) -ne 0
        $car=$line.Substring(12,2)
        $regs=$line.Substring(22,12)
        Write-Output "LIMIT $n ACC_MR_DR=$regs FAULT=$fault CAR=$car RAW=$line"
        if(($status -band 7) -ne $n -or ($status -band 96) -ne 64 -or $fault -ne ($n -ge 6) -or
          $regs -ne $answers[$n] -or $line.Substring(34,4) -ne '8000'){throw "Mismatch at $n"}
        if(($n -eq 6 -and $car -ne '43') -or ($n -eq 7 -and $car -ne '7F')){throw "Unexpected fault at $n"}
    }
    Write-Output 'LIMITS_PASS cases=8 overflow=wrap16 div0=trap illegal=trap'
} finally{
    if($sp.IsOpen){$sp.Close()}
    $sp.Dispose()
}
