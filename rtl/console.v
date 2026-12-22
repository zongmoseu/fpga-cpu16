`timescale 1ns/1ps

// UART, 8 data bits, 1 stop bit, 115200 baud at 50 MHz. No derived clocks.
// '?' captures a coherent 160-bit board snapshot and sends 40 hex digits + CR LF.
module console #(parameter CLKS=434)(
    input clk, input rx, output reg tx=1'b1,
    input [159:0] snapshot, output reg [7:0] command=0, output reg valid=0
);
    (* ASYNC_REG="TRUE" *) reg [1:0] rx_sync=2'b11;
    reg [9:0] rc=0;
    reg [3:0] rn=0;
    reg [7:0] shift=0;
    always @(posedge clk) begin
        rx_sync<={rx_sync[0],rx};
        valid<=0;
        if(rn==0) begin
            if(!rx_sync[1]) begin rn<=1; rc<=CLKS/2-1; end
        end else if(rc!=0) rc<=rc-1'b1;
        else begin
            rc<=CLKS-1;
            if(rn==1) rn<=rx_sync[1] ? 0 : 2;
            else if(rn==10) begin
                rn<=0; command<=shift; valid<=rx_sync[1];
            end else begin
                shift<={rx_sync[1],shift[7:1]};
                rn<=rn+1'b1;
            end
        end
    end
    reg [159:0] buffer=0;
    reg [5:0] pos=42;
    reg [9:0] tc=0;
    reg [3:0] tn=0;
    reg [8:0] bits=9'h1ff;
    wire [3:0] nibble=buffer[159:156];
    wire [7:0] ch=pos==40 ? 8'h0d : pos==41 ? 8'h0a :
                  nibble<10 ? (8'h30+nibble) : (8'h37+nibble);
    always @(posedge clk) begin
        if(tn!=0) begin
            if(tc!=0) tc<=tc-1'b1;
            else begin
                tx<=bits[0]; bits<={1'b1,bits[8:1]};
                tc<=CLKS-1; tn<=tn-1'b1;
            end
        end else if(pos<42) begin
            bits<={1'b1,ch}; tx<=0; tc<=CLKS-1; tn<=10;
            pos<=pos+1'b1; buffer<={buffer[155:0],4'd0};
        end else if(valid && command=="?") begin
            pos<=0; buffer<=snapshot;
        end
    end
endmodule
