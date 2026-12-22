# Windows PowerShell 5.1+; launch from anywhere. Build directories are never reused.
param([ValidateSet("simulate","rebuild","practice","practice-bit","program","wave","create")][string]$Action="simulate",
      [string]$Coe="", [string]$Bit="", [string]$Vivado="")
$ErrorActionPreference="Stop"
$root=Split-Path $PSScriptRoot -Parent
if(!$Vivado){
    if(Test-Path "D:\Xilinx\Vivado\2019.2\bin\vivado.bat"){$Vivado="D:\Xilinx\Vivado\2019.2\bin\vivado.bat"}
    elseif($env:XILINX_VIVADO){$Vivado=Join-Path $env:XILINX_VIVADO 'bin\vivado.bat'}
    else{$Vivado=(Get-Command vivado.bat).Source}
}
if(!$Coe){$Coe=Join-Path $root 'coe\practice.coe'}
if(!$Bit){$Bit=Join-Path $root 'bit\board_top.bit'}
$Coe=(Resolve-Path -LiteralPath $Coe).Path
if($Action -eq "program"){$Bit=(Resolve-Path -LiteralPath $Bit).Path}
$run=Join-Path $root ("runs\"+(Get-Date -Format "MMdd_HHmmss_fff"))
New-Item -ItemType Directory -Path $run | Out-Null
function Invoke-CourseVivado([string]$Script,[string[]]$TclArguments){
    & $Vivado -mode batch -nojournal -log "$Script.log" -source "$PSScriptRoot\$Script.tcl" -tclargs @TclArguments
    if($LASTEXITCODE -ne 0){throw "Vivado $Script failed in $run"}
}
Push-Location $run
try{
    switch($Action){
        "wave" {& $Vivado -mode gui -source "$PSScriptRoot\show_wave.tcl"}
        "program" {Invoke-CourseVivado "download" @($Bit)}
        "simulate" {Invoke-CourseVivado "create" @("prj");Invoke-CourseVivado "simulate" @("prj/cpu16.xpr","results")}
        "rebuild" {Invoke-CourseVivado "create" @("prj");Invoke-CourseVivado "build" @("prj/cpu16.xpr","results")}
        "create" {Invoke-CourseVivado "create" @("prj")}
        "practice" {Invoke-CourseVivado "practice" @("prj",$Coe)}
        "practice-bit" {Invoke-CourseVivado "practice" @("prj",$Coe);Invoke-CourseVivado "build" @("prj/cpu16.xpr","results")}
    }
    Write-Output "Run folder: $run"
} finally {Pop-Location}
