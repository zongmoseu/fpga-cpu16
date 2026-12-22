`timescale 1ns/1ps
// 暂存第二个操作数，供 ALU 运算。
module reg_br(
    input clk, reset,
    input [15:0] mbr, input C7,
    output reg [15:0] br
);
    always @(posedge clk) begin
        if (reset) br <= 0;
        else if (C7) br <= mbr;
    end
endmodule
