# Usage: vivado -mode batch -source tools/create.tcl -tclargs project_dir [ram.coe] [rom.coe]
set root [file normalize [file join [file dirname [info script]] ..]]
set out [file join $root project]
set ramfile $root/coe/demo.coe
set romfile $root/coe/control.coe
if {$argc>0} {set out [file normalize [lindex $argv 0]]}
if {$argc>1} {set ramfile [file normalize [lindex $argv 1]]}
if {$argc>2} {set romfile [file normalize [lindex $argv 2]]}
if {![file exists $ramfile] || ![file exists $romfile]} {error "Missing COE"}
if {[file exists $out/cpu16.xpr]} {error "Project already exists in $out. Choose a new directory."}
create_project cpu16 $out -part xc7a75tfgg484-2
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]
source $root/tools/ips.tcl
make_mem main_ram Single_Port_RAM 16 256 $ramfile
make_mem control_rom Single_Port_ROM 27 128 $romfile
add_files -norecurse [glob $root/rtl/*.v]
if {[file exists $root/board/hx75.xdc]} {add_files -fileset constrs_1 -norecurse $root/board/hx75.xdc}
add_files -fileset sim_1 -norecurse [glob $root/sim/*.sv]
set_property top board_top [get_filesets sources_1]
set_property top tb_demo [get_filesets sim_1]
set_property xsim.simulate.runtime {240us} [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
puts "READY $out/cpu16.xpr"

