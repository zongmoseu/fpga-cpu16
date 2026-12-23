`timescale 1ns/1ps

// 选做 DIV。只计算一轮，重复次数由 ROM 中连续的 16 行 C25 决定。
// MBR 保存原被除数，BR 保存原除数，不需要额外的符号或计数寄存器。
module div_step(
    input [15:0] acc, br, dr, mbr,
    input init_div, one_bit, fix_sign,
    output reg [15:0] next_acc, next_dr
);
    wire [15:0] divisor = br[15] ? -br : br;
    wire [16:0] trial = {dr, acc[15]};
    always @* begin
        next_acc = acc;
        next_dr = dr;
        if (init_div) begin
            next_acc = acc[15] ? -acc : acc;
            next_dr = 0;
        end
        if (one_bit) begin
            if (trial >= divisor) begin
                next_dr = trial - divisor;
                next_acc = {acc[14:0],1'b1};
            end else begin
                next_dr = trial[15:0];
                next_acc = {acc[14:0],1'b0};
            end
        end
        if (fix_sign) begin
            if (mbr[15] != br[15]) next_acc = -acc;
            if (mbr[15]) next_dr = -dr;
        end
    end
endmodule
