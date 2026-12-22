`timescale 1ns/1ps
// 数据缓冲寄存器。取指、读操作数及 STORE 都经过这里。
module reg_mbr(
    input clk, reset,
    input [15:0] ram_q, acc, input C3, C11,
    output reg [15:0] mbr
);
    always @(posedge clk) begin
        if (reset) mbr <= 0;
        else if (C3)  mbr <= ram_q;
        else if (C11) mbr <= acc;
    end
endmodule
