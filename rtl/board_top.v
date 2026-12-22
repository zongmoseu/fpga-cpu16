`timescale 1ns/1ps

// HX7A75 (XC7A75T-FGG484-2). The board shell alone handles UI and serial I/O.
// The RAM address is borrowed for inspection only AFTER HALT.
module board_top #(parameter CLKS=434, parameter DB=19)(
    input clk, input [3:0] key_n, sw, input rx, output tx,
    output [3:0] led, output [7:0] sel, dig
);
    wire [3:0] pressed, switches, pulse;
    keys #(.DB(DB)) frontend(clk,key_n,sw,pressed,switches,pulse);
    reg [7:0] power=0;
    reg [25:0] beat=0;
    reg [2:0] demo=0, page=0;
    reg restart=1, running=1, one_inst=0, one_micro=0;
    reg sel_high=0;
    reg [7:0] peek=8'ha4;
    reg [1:0] hex_left=0;
    reg [3:0] first_hex=0;
    wire [7:0] pc,ir,mar;
    wire [15:0] mbr,br,acc,mr,dr,ram_q;
    wire [6:0] car;
    wire [26:0] cbr;
    wire ready,fire,retired,halted,fault,ram_we;
    wire [7:0] command;
    wire valid;
    wire number=valid && hex_left==0 && command>="0" && command<="7";
    wire cmd=valid && hex_left==0;
    wire local_reset=pressed[0] || pulse[0];
    wire reset=!(&power) || local_reset || restart;
    wire tick=running || one_inst || one_micro;
    wire [7:0] entry={1'b0,demo,4'h0};
    wire [7:0] addr=halted ? peek : mar;
    wire [7:0] status={fault,halted,tick,ready,1'b0,demo};
    wire [159:0] snapshot={16'hc016,status,pc,ir,mar,1'b0,car,mbr,br,acc,mr,dr,ram_q,addr};
    console #(.CLKS(CLKS)) link(clk,rx,tx,snapshot,command,valid);
    cpu16 core(.clk(clk),.reset(reset),.tick(tick),.entry(entry),.ram_q(ram_q),
        .ram_we(ram_we),.pc(pc),.ir(ir),.mar(mar),.mbr(mbr),.br(br),.acc(acc),
        .mr(mr),.dr(dr),.car(car),.cbr(cbr),.ready(ready),.fire(fire),
        .retired(retired),.halted(halted),.fault(fault));
    main_ram memory(.clka(clk),.wea(ram_we),.addra(addr),.dina(mbr),.douta(ram_q));

    wire hex_digit=command>="0" && command<="9";
    wire hex_letter=command>="A" && command<="F";
    wire [3:0] hex_value=hex_digit ? command[3:0] : command[3:0]+4'd9;
    always @(posedge clk) begin
        beat<=beat+1'b1;
        if(!(&power)) power<=power+1'b1;
        restart<=0;
        if(!(&power) || local_reset || number || (cmd && command=="R")) begin
            demo<=local_reset ? switches[2:0] : number ? command[2:0] : 3'd0;
            running<=!local_reset && (number || !(&power));
            restart<=1; one_micro<=0; one_inst<=0; page<=0; peek<=8'ha4; hex_left<=0;
        end else begin
            if(!restart && halted) begin running<=0; one_inst<=0; one_micro<=0; end
            if(retired) one_inst<=0;
            if(fire) one_micro<=0;
            if(!halted && !restart) begin
                if(pulse[1] || (cmd && (command=="G" || command=="P"))) begin
                    running<=pulse[1] ? ~running : command=="G";
                    one_inst<=0; one_micro<=0;
                end else if(!tick && (pulse[2] || (cmd && (command=="M" || command=="I")))) begin
                    one_inst<=pulse[2] ? switches[3] : command=="I";
                    one_micro<=pulse[2] ? !switches[3] : command=="M";
                end
            end
            if(cmd && command==":") hex_left<=2;
            if(valid && hex_left!=0) begin
                if(hex_digit || hex_letter) begin
                    if(hex_left==2) first_hex<=hex_value;
                    else peek<={first_hex,hex_value};
                    hex_left<=hex_left-1'b1;
                end else hex_left<=0;
            end
            if(pulse[3]) page<=page==6 ? 0 : page+1'b1;
        end
        if((pulse[3] && pressed[0]) || (cmd && command=="S")) sel_high<=~sel_high;
    end
    reg [31:0] display;
    always @* begin
        case(page)
            0: begin
                if(fault) display={16'hdead,1'b0,car,ir};
                else if(!halted) display={pc,ir,acc};
                else case(demo)
                    0: display={16'd0,ram_q};
                    1,2,3: display={mr,acc};
                    4: display={acc,dr};
                    default: display={16'd0,acc};
                endcase
            end
            1: display={pc,ir,acc};
            2: display={1'b0,car,mar,mbr};
            3: display={br,dr};
            4: display={acc,mr};
            5: display={5'd0,cbr};
            default: display=32'h01234567;
        endcase
    end
    panel digits(clk,display,sel_high,sel,dig);
    assign led={tick && !reset, fault, halted, beat[24]};
endmodule

