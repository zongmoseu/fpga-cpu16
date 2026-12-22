`timescale 1ns/1ps
// 除法余数寄存器，仅选做 DIV 时更新。
module reg_dr(
    input clk, reset,
    input [15:0] remainder, input div_write,
    output reg [15:0] dr
);
    always @(posedge clk) begin
        if (reset) dr <= 0;
        else if (div_write) dr <= remainder;
    end
endmodule
