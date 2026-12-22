`timescale 1ns/1ps
// 指令寄存器。只取 MBR 高八位，之后 MBR 可以改存操作数。
module reg_ir(
    input clk, reset,
    input [15:0] mbr, input C4,
    output reg [7:0] ir
);
    always @(posedge clk) begin
        if (reset) ir <= 0;
        else if (C4) ir <= mbr[15:8];
    end
endmodule
