`timescale 1ns/1ps
// 地址寄存器。复位时与 PC 一致，保证第一次可以直接取指。
module reg_mar(
    input clk, reset,
    input [7:0] entry, pc, x, input C5, C10,
    output reg [7:0] mar
);
    always @(posedge clk) begin
        if (reset) mar <= entry;
        else if (C5)  mar <= x;
        else if (C10) mar <= pc;
    end
endmodule
