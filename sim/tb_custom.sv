`timescale 1ns/1ps

// For a new COE file. Start at 00, print STORE transactions and final registers.
// No assumptions about the contents of the user's program.
module tb_custom;
    reg clk=0,reset=1,tick=1;
    wire [7:0] entry=0;
    wire [7:0] pc,ir,mar;
    wire [15:0] mbr,br,acc,mr,dr,ram_q;
    wire [6:0] car;
    wire [26:0] cbr;
    wire ready,fire,retired,halted,fault,ram_we;
    cpu16 dut(.*);
    main_ram memory(.clka(clk),.wea(ram_we),.addra(mar),.dina(mbr),.douta(ram_q));
    always #10 clk=~clk;
    always @(posedge clk)
        if(ram_we) $display("STORE M[%02h]=%04h",mar,mbr);
    initial begin
        repeat(4) @(negedge clk);
        reset=0;
        repeat(500000) begin
            @(negedge clk);
            if(halted) begin
                if(fault) $fatal(1,"FAULT IR=%h PC=%h CAR=%h",ir,pc,car);
                $display("CUSTOM_HALT PC=%h ACC=%h MR=%h DR=%h",pc,acc,mr,dr);
                $finish;
            end
        end
        $fatal(1,"No HALT after 500000 clocks");
    end
endmodule
