# Build an existing project. No programming, no flash operations.
if {$argc!=2} {error "Use -tclargs project/cpu16.xpr output_directory"}
set dest [file normalize [lindex $argv 1]]
file mkdir $dest
open_project [file normalize [lindex $argv 0]]
set_property top board_top [get_filesets sources_1]
update_compile_order -fileset sources_1
reset_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 3
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {error "Implementation did not finish"}
open_run impl_1
report_utilization -file $dest/utilization.rpt
report_timing_summary -delay_type min_max -max_paths 5 -file $dest/timing.rpt
report_drc -file $dest/drc.rpt
report_io -file $dest/pins.rpt
report_cdc -file $dest/cdc.rpt
set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
if {$setup eq "" || $hold eq "" || $setup<0 || $hold<0} {error "Timing failure"}
set src [get_property DIRECTORY [get_runs impl_1]]/board_top.bit
file copy -force $src $dest/board_top.bit
puts "BITSTREAM_PASS setup=$setup hold=$hold"
close_project
exit
