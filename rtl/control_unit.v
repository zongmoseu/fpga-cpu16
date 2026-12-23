`timescale 1ns/1ps

// 微程序控制器。case 只负责找首地址，各拍做什么完全由 control.coe 决定。
// CAR 直接接同步 ROM 地址口，ROM 自带的一拍输出作为 CBR。
// ready=0 等待读 ROM，ready=1 时允许执行。暂停时 CAR 不变。
module control_unit(
    input clk, reset, tick,
    input [7:0] ir,
    input zero_br,
    output reg [6:0] car,
    output [26:0] cbr,
    output reg ready,
    output fire, retired, halted, fault
);
    reg [6:0] start_addr;
    always @* begin
        case (ir)
            8'h01: start_addr = 7'h08; // STORE
            8'h02: start_addr = 7'h10; // LOAD
            8'h03: start_addr = 7'h18; // ADD
            8'h04: start_addr = 7'h20; // SUB
            8'h05: start_addr = 7'h28; // JMPGEZ
            8'h06: start_addr = 7'h2C; // JMP
            8'h07: start_addr = 7'h30; // HALT
            8'h08: start_addr = 7'h38; // MPY
            8'h09: start_addr = 7'h40; // DIV
            8'h0A: start_addr = 7'h58; // AND
            8'h0B: start_addr = 7'h60; // OR
            8'h0C: start_addr = 7'h68; // NOT
            8'h0D: start_addr = 7'h70; // SHIFTR
            8'h0E: start_addr = 7'h78; // SHIFTL
            default: start_addr = 7'h7F;
        endcase
    end

    control_rom cm(.clka(clk), .addra(car), .douta(cbr));
    assign fault = ready && (cbr[23] || (cbr[24] && zero_br));
    assign halted = (ready && cbr[22]) || fault;
    assign fire = ready && tick && !reset && !halted;
    assign retired = fire && cbr[2];

    always @(posedge clk) begin
        if (reset) begin
            car <= 0;
            ready <= 0;
        end else if (fire) begin
            if (cbr[0]) car <= car + 1'b1;     // C0 顺序
            if (cbr[1]) car <= start_addr;     // C1 分派
            if (cbr[2]) car <= 0;              // C2 返回取指
            ready <= 0;
        end else begin
            ready <= 1;
        end
    end
endmodule
