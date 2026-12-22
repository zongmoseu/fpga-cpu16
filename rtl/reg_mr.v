`timescale 1ns/1ps
// 乘积的高十六位，仅 MPY 时写入。
module reg_mr(
    input clk, reset,
    input [15:0] high, input C16,
    output reg [15:0] mr
);
    always @(posedge clk) begin
        if (reset) mr <= 0;
        else if (C16) mr <= high;
    end
endmodule
