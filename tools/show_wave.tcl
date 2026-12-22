# With Vivado running, source this file in the Tcl console.
set base [file normalize [file join [file dirname [info script]] ../evidence]]
open_wave_database $base/tb_demo.wdb
create_wave_config
foreach s {clk reset entry tick pc ir car ready cbr fire mar mbr br acc mr dr ram_we addr ram_q retired halted fault} {
    add_wave -radix hex [get_objects /tb_demo/$s]
}
foreach {t name} {
    960 LOAD_A2_ACC_0064
    207500 SUM_A4_13BA
    208440 MPY_6_by_5
    209380 MPY_neg6_by_5
    210320 MPY_neg6_by_neg5
    211940 DIV_neg31_by_5
    215360 LOGIC
    217840 BRANCH
    223380 MIXED
} {
    add_wave_marker -name $name $t ns
}
set_property needs_save false [current_wave_config]
puts "SUM near 207.46 us. MPY completions at 208.44, 209.38, 210.32 us. DIV at 211.94 us."


