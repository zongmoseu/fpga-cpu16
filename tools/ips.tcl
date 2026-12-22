# Called within a Vivado 2019.2 project. Keep native synchronous latency at one.
proc make_mem {module kind width depth coe} {
    create_ip -name blk_mem_gen -vendor xilinx.com -library ip -version 8.4 -module_name $module
    set ip [get_ips $module]
    set_property -dict [list CONFIG.Memory_Type $kind \
        CONFIG.Write_Width_A $width CONFIG.Read_Width_A $width \
        CONFIG.Write_Depth_A $depth CONFIG.Enable_A {Always_Enabled} \
        CONFIG.Register_PortA_Output_of_Memory_Primitives {false} \
        CONFIG.Register_PortA_Output_of_Memory_Core {false} \
        CONFIG.Load_Init_File {true} CONFIG.Coe_File [file normalize $coe]] $ip
    if {$kind eq "Single_Port_RAM"} {set_property CONFIG.Operating_Mode_A WRITE_FIRST $ip}
    set_property generate_synth_checkpoint false [get_files $module.xci]
    generate_target all $ip
    puts "MEMORY $module [get_property CONFIG.Memory_Type $ip] [get_property CONFIG.Write_Depth_A $ip] x [get_property CONFIG.Read_Width_A $ip]"
}

