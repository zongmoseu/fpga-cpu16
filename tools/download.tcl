# Volatile JTAG programming only. No SPI flash operations.
if {$argc<1} {error "Supply board_top.bit and optionally the cable serial."}
set bit [file normalize [lindex $argv 0]]
if {![file isfile $bit] || [file extension $bit] ne ".bit"} {error "Not a bitstream"}
open_hw_manager
connect_hw_server -url localhost:3121
set targets [get_hw_targets -quiet]
if {$argc>1} {
    set cable [lindex $argv 1]
    set targets [get_hw_targets -quiet "*/$cable"]
}
if {[llength $targets]!=1} {error "Expected exactly one selected JTAG target, found: $targets"}
current_hw_target [lindex $targets 0]
open_hw_target
set ds [get_hw_devices -quiet]
if {[llength $ds]!=1} {error "Unexpected chain: $ds"}
set d [lindex $ds 0]
set part [get_property PART $d]
set id [get_property IDCODE_HEX $d]
puts "HW_SCAN part=$part IDCODE=$id"
if {$part ne "xc7a75t" || ![regexp -nocase {^[0-9a-f]3632093$} $id]} {error "ID mismatch"}
set_property PROGRAM.FILE $bit $d
program_hw_devices $d
refresh_hw_device -update_hw_probes false $d
foreach prop [list_property $d] {
    if {[regexp {CONFIG_STATUS.*(DONE|CRC_ERROR|IDCODE_ERROR|EOS)} $prop]} {
        puts "$prop = [get_property $prop $d]"
    }
}
puts "JTAG_PROGRAMMED $part $id"
close_hw_target
disconnect_hw_server
close_hw_manager
exit
