# Write genuine XSim logs. Keep the example WDB for viewing in Vivado.
if {$argc<2} {error "Use -tclargs project/cpu16.xpr evidence_dir"}
set prj [file normalize [lindex $argv 0]]
set dest [file normalize [lindex $argv 1]]
file mkdir $dest

open_project $prj
set sims [list tb_demo tb_stress tb_board]
set path [file join [file dirname $prj] cpu16.sim sim_1 behav xsim]
foreach tb $sims {
    set_property top $tb [get_filesets sim_1]
    set_property xsim.simulate.runtime 0ns [get_filesets sim_1]
    update_compile_order -fileset sim_1
    launch_simulation -simset sim_1 -mode behavioral
    if {$tb eq "tb_demo"} {
        foreach s {clk reset entry tick pc ir car ready cbr fire mar mbr br acc mr dr ram_we addr ram_q retired halted fault} {
            log_wave /tb_demo/$s
        }
    }
    run all
    close_sim
    file copy -force $path/simulate.log $dest/$tb.log
    set f [open $dest/$tb.log r]
    set data [read $f]
    close $f
    if {![regexp {(DEMO|STRESS|BOARD)_PASS} $data]} {error "Missing PASS marker for $tb"}
    if {$tb eq "tb_demo"} {
        file copy -force $path/tb_demo_behav.wdb $dest/tb_demo.wdb
    }
}
set_property top [lindex $sims 0] [get_filesets sim_1]
set_property xsim.simulate.runtime 240us [get_filesets sim_1]
close_project
puts "ALL_SIMULATIONS_PASS $sims"
exit

