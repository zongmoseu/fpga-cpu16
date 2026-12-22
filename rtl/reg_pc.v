`timescale 1ns/1ps
// 程序计数器。跳转时，X 是指令的低八位，不再读一次 RAM。
module reg_pc(
    input clk, reset,
    input [7:0] entry, x, input negative, C6, C14, C15,
    output reg [7:0] pc
);
    always @(posedge clk) begin
        if (reset) pc <= entry;
        else if (C6)  pc <= pc + 1'b1;
        else if (C14) pc <= x;
        else if (C15) pc <= negative ? pc + 1'b1 : x;
    end
endmodule
