`timescale 1ns/1ps

// 读这一个文件即可看清寄存器之间的连接。每个寄存器独立例化。
// 主存接口是地址 mar、写数据 mbr、写使能 ram_we 和读数据 ram_q。
// 其余输出供观察，不能通过观察口修改 CPU 内部寄存器。
module cpu16(
    input clk, reset, tick, input [7:0] entry,
    input [15:0] ram_q, output ram_we,
    output [7:0] pc, ir, mar, output [15:0] mbr, br, acc, mr, dr,
    output [6:0] car, output [26:0] cbr,
    output ready, fire, retired, halted, fault
);
    control_unit cu(.clk(clk), .reset(reset), .tick(tick), .ir(ir),
        .zero_br(br==0), .car(car), .cbr(cbr), .ready(ready),
        .fire(fire), .retired(retired), .halted(halted), .fault(fault));

    // C[n] 就是课件中的 Cn。仅在这条微指令真正执行时才有效。
    wire [26:0] C = fire ? cbr : 27'd0;
    assign ram_we = C[12];
    reg_pc  u_pc (.clk(clk), .reset(reset), .entry(entry), .x(mbr[7:0]),
                  .negative(acc[15]), .C6(C[6]), .C14(C[14]), .C15(C[15]), .pc(pc));
    reg_mar u_mar(.clk(clk), .reset(reset), .entry(entry), .pc(pc), .x(mbr[7:0]),
                  .C5(C[5]), .C10(C[10]), .mar(mar));
    reg_mbr u_mbr(.clk(clk), .reset(reset), .ram_q(ram_q), .acc(acc),
                  .C3(C[3]), .C11(C[11]), .mbr(mbr));
    reg_ir  u_ir (.clk(clk), .reset(reset), .mbr(mbr), .C4(C[4]), .ir(ir));
    reg_br  u_br (.clk(clk), .reset(reset), .mbr(mbr), .C7(C[7]), .br(br));

    wire [15:0] result, high;
    wire alu_write = C[9] || C[13] || C[16] || C[17] || C[18] || C[19] || C[20] || C[21];
    alu16 alu(.acc(acc), .br(br), .add(C[9]), .sub(C[13]), .mpy(C[16]),
              .bit_and(C[17]), .bit_or(C[18]), .invert(C[19]), .shr(C[20]), .shl(C[21]),
              .result(result), .high(high));
    reg_mr u_mr(.clk(clk), .reset(reset), .high(high), .C16(C[16]), .mr(mr));

    // 选做除法与基本 ALU 分开。C24 到 C26 只出现在 DIV 微程序。
    wire [15:0] div_result, remainder;
    wire div_write = C[24] || C[25] || C[26];
    div_step div(.acc(acc), .br(br), .dr(dr), .mbr(mbr),
                 .init_div(C[24]), .one_bit(C[25]), .fix_sign(C[26]),
                 .next_acc(div_result), .next_dr(remainder));
    reg_dr u_dr(.clk(clk), .reset(reset), .remainder(remainder), .div_write(div_write), .dr(dr));
    reg_acc u_acc(.clk(clk), .reset(reset), .result(result), .div_result(div_result),
                  .C8(C[8]), .alu_write(alu_write), .div_write(div_write), .acc(acc));
endmodule
