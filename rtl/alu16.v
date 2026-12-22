`timescale 1ns/1ps

// 组合 ALU。普通操作由对应的控制位选通，结果在上升沿写入 ACC。
// 乘法两端均为 signed，完整的 32 位结果拆给 MR 和 ACC。
module alu16(
    input [15:0] acc, br,
    input add, sub, mpy, bit_and, bit_or, invert, shr, shl,
    output reg [15:0] result,
    output [15:0] high
);
    wire signed [15:0] a = acc;
    wire signed [15:0] b = br;
    wire signed [31:0] product = a * b;
    assign high = product[31:16];

    always @* begin
        result = acc;
        if (add)     result = acc + br;
        if (sub)     result = acc - br;
        if (mpy)     result = product[15:0];
        if (bit_and) result = acc & br;
        if (bit_or)  result = acc | br;
        if (invert)  result = ~acc;
        if (shr)     result = acc >> 1;
        if (shl)     result = acc << 1;
    end
endmodule
