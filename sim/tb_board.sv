`timescale 1ns/1ps

// Complete board simulation including pins. Only debounce and UART periods are
// shortened; CPU, BMG clocks and display scanning are the production versions.
module tb_board;
    localparam BIT=16;
    reg clk=0,rx=1;
    reg [3:0] key_n=15,sw=0;
    wire [3:0] led;
    wire [7:0] sel,dig;
    wire tx;
    board_top #(.CLKS(BIT),.DB(3)) dut(.*);
    always #10 clk=~clk;
    reg [7:0] seen=0;
    integer k;
    reg [7:0] ascii;
    reg [159:0] payload;
    task automatic push(input integer button);
        begin
            key_n[button]=0; repeat(18) @(negedge clk);
            key_n[button]=1; repeat(18) @(negedge clk);
        end
    endtask
    task automatic send(input [7:0] data);
        integer j;
        begin
            rx=0; repeat(BIT) @(negedge clk);
            for(j=0;j<8;j=j+1) begin rx=data[j]; repeat(BIT) @(negedge clk); end
            rx=1; repeat(BIT) @(negedge clk);
        end
    endtask
    task automatic receive(output [7:0] data);
        integer j;
        begin
            @(negedge tx);repeat(BIT+BIT/2) @(negedge clk);
            for(j=0;j<8;j=j+1) begin data[j]=tx;repeat(BIT) @(negedge clk);end
            if(tx!==1) $fatal(1,"UART stop bit");
        end
    endtask
    initial begin
        #6000000;
        $fatal(1,"board timeout");
    end
    initial begin
        repeat(11500) @(negedge clk);
        if(!led[1] || led[2] || dut.display!==32'h000013ba) $fatal(1,"power-up sum");
        // Allow every digit latched during execution to refresh once after HALT.
        repeat(66000) @(negedge clk);
        repeat(66000) begin
            @(negedge clk);
            if(sel!=8'hff) begin
                if((~sel & (~sel-8'h1))!=8'd0) $fatal(1,"non-exclusive SEL");
                seen=seen | (~sel);
                case(sel)
                  8'hfe,8'hfd,8'hfb,8'hf7:if(dig!==8'hc0) $fatal(1,"zero: sel=%h dig=%h data=%h",sel,dig,dut.display);
                  8'hef:if(dig!==8'hf9) $fatal(1,"one");
                  8'hdf:if(dig!==8'hb0) $fatal(1,"three");
                  8'hbf:if(dig!==8'h83) $fatal(1,"b");
                  8'h7f:if(dig!==8'h88) $fatal(1,"A");
                  default:$fatal(1,"select");
                endcase
            end
        end
        if(seen!==8'hff) $fatal(1,"missed digit");
        sw=2;push(0);
        if(dut.pc!=='h20 || dut.tick) $fatal(1,"button select");
        push(2);
        if(dut.car!=1 || dut.tick) $fatal(1,"micro step");
        sw=10;push(2);
        if(dut.car!=0 || dut.acc!=='hfffa || dut.pc!=='h21) $fatal(1,"instruction step");
        push(1); repeat(100) @(negedge clk);
        if(dut.display!==32'hffffffe2) $fatal(1,"run MPY");
        push(3);
        if(dut.display!==32'h2207ffe2) $fatal(1,"page");
        send("4");repeat(140) @(negedge clk);
        if(dut.display!==32'hfffaffff) $fatal(1,"serial program");
        send(":");send("B");send("4");
        fork
            send("?");
            begin
                payload=0;
                for(k=0;k<40;k=k+1) begin
                    receive(ascii);
                    if(ascii>="0" && ascii<="9") payload={payload[155:0],ascii[3:0]};
                    else if(ascii>="A" && ascii<="F") payload={payload[155:0],ascii[3:0]+4'd9};
                    else $fatal(1,"non-hex UART data");
                end
                receive(ascii);if(ascii!==13) $fatal(1,"no CR");
                receive(ascii);if(ascii!==10) $fatal(1,"no LF");
            end
        join
        if(payload!==160'hc016544207423007000005fffa0000ffffffe1b4)
            $fatal(1,"serial snapshot %h",payload);
        $display("BOARD_PASS 8 digits, 4 keys, mode switch, UART tx/rx. RAW=%h",payload);
        $finish;
    end
endmodule
