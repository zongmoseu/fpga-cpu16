# Run any new COE on the same CPU before generating a new bitstream.
if {$argc!=2} {error "Use -tclargs NEW_PROJECT_DIR MY_PROGRAM.coe"}
set root [file normalize [file join [file dirname [info script]] ..]]
source $root/tools/create.tcl
set_property top tb_custom [get_filesets sim_1]
set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
set f [open $out/cpu16.sim/sim_1/behav/xsim/simulate.log r]
set result [read $f]
close $f
if {![string match *CUSTOM_HALT* $result]} {error "Program did not halt cleanly"}
set_property xsim.simulate.runtime 10ms [get_filesets sim_1]
close_project
exit
