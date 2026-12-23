`timescale 1ns/1ps
// 累加器。LOAD 先用 C8 清零，再用 C9 加 BR。
module reg_acc(
    input clk, reset,
    input [15:0] result, div_result, input C8, alu_write, div_write,
    output reg [15:0] acc
);
    always @(posedge clk) begin
        if (reset) acc <= 0;
        else if (C8) acc <= 0;
        else if (alu_write) acc <= result;
        else if (div_write) acc <= div_result;
    end
endmodule
