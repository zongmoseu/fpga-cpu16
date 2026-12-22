`timescale 1ns/1ps

// Inputs are debounced after two flip-flops. SW1 and KEY1 both have index 0.
module keys #(parameter DB=19)(
    input clk, input [3:0] key_n, sw,
    output reg [3:0] pressed=0, output reg [3:0] switches=0,
    output [3:0] pulse
);
    (* ASYNC_REG="TRUE" *) reg [3:0] ka=0,kb=0,sa=0,sb=0;
    reg [3:0] old=0;
    always @(posedge clk) begin
        ka<=~key_n; kb<=ka; old<=pressed;
        sa<=sw; sb<=sa; switches<=sb;
    end
    genvar k;
    generate for(k=0;k<4;k=k+1) begin: filter
        reg [DB-1:0] count=0;
        always @(posedge clk) begin
            if(pressed[k]==kb[k]) count<=0;
            else if(&count) begin pressed[k]<=kb[k]; count<=0; end
            else count<=count+1'b1;
        end
    end endgenerate
    assign pulse=pressed & ~old;
endmodule

module panel(
    input clk, input [31:0] data, input sel_high,
    output reg [7:0] sel=8'hff, output reg [7:0] dig=8'hff
);
    // 50 MHz / 8192 / 8 = 763 Hz per digit. Blank before switching segments.
    reg [15:0] scan=0;
    wire [2:0] index=scan[15:13];
    wire [4:0] offset={~index,2'b00};
    wire [3:0] digit=data[offset +: 4];
    function [6:0] decode;
        input [3:0] value;
        begin
            case(value)
                0:decode=7'h40; 1:decode=7'h79; 2:decode=7'h24; 3:decode=7'h30;
                4:decode=7'h19; 5:decode=7'h12; 6:decode=7'h02; 7:decode=7'h78;
                8:decode=7'h00; 9:decode=7'h10; 10:decode=7'h08; 11:decode=7'h03;
                12:decode=7'h46; 13:decode=7'h21; 14:decode=7'h06; 15:decode=7'h0e;
                default:decode=7'h7f;
            endcase
        end
    endfunction
    always @(posedge clk) begin
        scan<=scan+1'b1;
        case(scan[12:0])
            0: sel<={8{~sel_high}};
            32: dig<={1'b1,decode(digit)};
            64: sel<=sel_high ? (8'b1<<index) : ~(8'b1<<index);
            default: ;
        endcase
    end
endmodule
