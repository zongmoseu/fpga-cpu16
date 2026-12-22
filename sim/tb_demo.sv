`timescale 1ns/1ps

// The same two Xilinx IPs as the board are used in this test.
// No behavioral copy of RAM or of the microprogram exists.
module tb_demo;
    reg clk=0, reset=1, tick=0;
    reg [7:0] entry=0, peek=8'ha4;
    wire [7:0] pc,ir,mar;
    wire [15:0] mbr,br,acc,mr,dr,ram_q;
    wire [6:0] car;
    wire [26:0] cbr;
    wire ready,fire,retired,halted,fault,ram_we;
    wire [7:0] addr=halted ? peek : mar;
    cpu16 dut(.*);
    main_ram memory(.clka(clk),.wea(ram_we),.addra(addr),.dina(mbr),.douta(ram_q));
    always #10 clk=~clk;
    integer steps,stores,retirements,writes_a4,total,opcode_mask;
    integer value,loops;
    // Check LOAD against all eight literal control words in slides 30 and 31.
    always @(posedge clk) if(fire) begin
        case(car)
            7'h00: if(cbr!==27'h009) $fatal(1,"C3 C0");
            7'h01: if(cbr!==27'h011) $fatal(1,"C4 C0");
            7'h02: if(cbr!==27'h002) $fatal(1,"C1");
            7'h10: if(cbr!==27'h061) $fatal(1,"C5 C6 C0");
            7'h11: if(cbr!==27'h009) $fatal(1,"C3 C0 operand");
            7'h12: if(cbr!==27'h181) $fatal(1,"C7 C8 C0");
            7'h13: if(cbr!==27'h201) $fatal(1,"C9 C0");
            7'h14: if(cbr!==27'h404) $fatal(1,"C10 C2");
        endcase
    end
    always @(posedge clk) begin
        if(reset) begin
            steps=0; stores=0; retirements=0; writes_a4=0; value=0; loops=0;
        end else begin
            if(fire) begin
                steps=steps+1;
                if (^cbr===1'bx) $fatal(1,"unknown control word");
                if (car==2) opcode_mask=opcode_mask | (1<<ir);
            end
            if(retired) retirements=retirements+1;
            if(ram_we) begin
                stores=stores+1;
                if(ir!==1 || !fire || car!==7'h0a) $fatal(1,"unexpected write");
                if(entry==0 && mar==8'ha4) begin
                    if(writes_a4!=0) value=value+101-writes_a4;
                    if(mbr!==value[15:0]) $fatal(1,"bad running sum");
                    writes_a4=writes_a4+1;
                end
            end
            if(fire && car==7'h28) loops=loops+1;
        end
    end
    task automatic check_mem(input [7:0] location,input [15:0] expected);
        begin
            peek=location;
            @(negedge clk);
            if(ram_q!==expected) $fatal(1,"M[%h] expected %h got %h",location,expected,ram_q);
            $display("  M[%02h]=%04h",location,ram_q);
        end
    endtask
    task automatic run_example(input [7:0] start,input [7:0] end_pc,
                    input [15:0] end_acc,input [15:0] end_mr,input [15:0] end_dr);
        integer cycles;
        begin
            @(negedge clk); reset=1; tick=0; entry=start; peek=8'ha4;
            repeat(3) @(negedge clk);
            reset=0; tick=1; cycles=0;
            while(halted!==1 && cycles<30000) begin
                @(negedge clk); cycles=cycles+1;
            end
            if(halted!==1 || fault!==0 || pc!==end_pc || ir!==7 ||
               acc!==end_acc || mr!==end_mr || dr!==end_dr)
                $fatal(1,"entry=%h pc=%h ir=%h car=%h acc=%h mr=%h dr=%h",start,pc,ir,car,acc,mr,dr);
            $display("PASS entry=%02h PC=%02h IR=%02h ACC=%04h MR=%04h DR=%04h clocks=%0d micro=%0d retired_excl_HALT=%0d writes=%0d time_ns=%0t",start,pc,ir,acc,mr,dr,cycles,steps,retirements,stores,$time);
            total=total+1;
            repeat(4) @(negedge clk);
            if(!halted || ram_we || pc!==end_pc || acc!==end_acc) $fatal(1,"HALT not stable");
        end
    endtask
    initial begin
        $timeformat(-9,0,"",12);
        total=0; opcode_mask=0;
        run_example(0,11,16'hffff,0,0);
        if(writes_a4!=102 || loops!=101 || retirements!=711 || stores!=204)
            $fatal(1,"sum loop counts");
        check_mem('ha4,'h13ba); check_mem('ha3,'hffff);
        run_example('h10,'h12,30,0,0);
        run_example('h20,'h22,'hffe2,'hffff,0);
        run_example('h30,'h32,30,0,0);
        run_example('h40,'h42,'hfffa,0,'hffff);
        run_example('h50,'h5b,'h8002,0,0);
        check_mem('hd0,'h00f0); check_mem('hd1,'h00f5); check_mem('hd2,'h8003);
        check_mem('hd3,'h4001); check_mem('hd4,'h8002);
        run_example('h60,'h6c,'h600d,0,0);
        run_example('h70,'h81,90,'hffff,2);
        check_mem('hd5,'hffc4); check_mem('hd7,90);
        if (opcode_mask!==32'h7ffe) $fatal(1,"opcode coverage %h",opcode_mask);
        $display("DEMO_PASS examples=%0d opcodes=14 mask=%h",total,opcode_mask);
        $finish;
    end
endmodule
