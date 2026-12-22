`timescale 1ns/1ps

// Independent arithmetic oracle. Only the TESTBENCH uses *, / and %.
// The test loader owns the real single-port BMG while CPU reset is asserted.
module tb_stress;
    reg clk=0,reset=1,tick=0,load=0;
    reg [7:0] entry=0,loc=0;
    reg [15:0] wd=0;
    wire [7:0] pc,ir,mar;
    wire [15:0] mbr,br,acc,mr,dr,ram_q;
    wire [6:0] car;
    wire [26:0] cbr;
    wire ready,fire,retired,halted,fault,ram_we;
    cpu16 dut(.*);
    main_ram memory(.clka(clk),.wea(load|ram_we),.addra(load?loc:mar),.dina(load?wd:mbr),.douta(ram_q));
    always #10 clk=~clk;
    integer tests=0,muls=0,divs=0,divzero=0,stalls=0,illegal=0;
    integer limits[0:12];
    reg [31:0] prng=32'hce16abcd;
    integer i,j;
    reg [7:0] opcode;
    reg [15:0] lhs,rhs;
    task automatic put(input [7:0] address,input [15:0] data);
        begin
            reset=1; tick=0; load=1; loc=address; wd=data;
            @(negedge clk);
        end
    endtask
    task automatic execute(input should_fault);
        integer clocks;
        reg [110:0] frozen;
        begin
            load=0;reset=0;clocks=0;
            while(halted!==1 && clocks<400) begin
                prng=prng^(prng<<13); prng=prng^(prng>>17); prng=prng^(prng<<5);
                tick=|prng[1:0];
                frozen={pc,ir,mar,car,acc,mr,dr,mbr,br};
                @(negedge clk);
                if(!tick) begin
                    stalls=stalls+1;
                    if(ram_we || frozen!=={pc,ir,mar,car,acc,mr,dr,mbr,br})
                        $fatal(1,"state changed during pause");
                end
                clocks=clocks+1;
            end
            if(halted!==1 || fault!==should_fault) $fatal(1,"trap mismatch or timeout, IR=%h CAR=%h",ir,car);
            tests=tests+1;
        end
    endtask
    task automatic trial(input [7:0] op,input signed [15:0] a,input signed [15:0] b);
        integer signed x,y,expected,product,q,r;

        begin
            x=a; y=b;
            put(0,16'h02f0); put(1,{op,8'hf1}); put(2,16'h0700);
            put('hf0,a); put('hf1,b);
            execute(op==9 && b==0);
            case(op)
                3: expected=x+y;
                4: expected=x-y;
                8: begin
                    product=x*y; muls=muls+1;
                    if({mr,acc}!==product)
                        $fatal(1,"MPY %d * %d: ACC:MR=%h:%h expected %h",x,y,acc,mr,product);
                end
                9: begin
                    if(b==0) begin
                        divzero=divzero+1;
                        if(car!==7'h43 || acc!==a || dr!==0) $fatal(1,"divide-by-zero handling");
                    end else begin
                        q=x/y; r=x%y; divs=divs+1;
                        if(acc!==q[15:0] || dr!==r[15:0])
                            $fatal(1,"DIV %d / %d: %h,%h expected %h,%h",x,y,acc,dr,q[15:0],r[15:0]);
                    end
                end
                10:expected=x&y;
                11:expected=x|y;
                12:expected=~y;
                13:expected=(x&65535)>>1;
                14:expected=x<<1;
                default:$fatal(1,"test error");
            endcase
            if(op!=8 && op!=9 && acc!==expected[15:0])
                $fatal(1,"ALU op=%h %h %h: got %h expected %h",op,a,b,acc,expected[15:0]);
        end
    endtask
    initial begin
        limits[0]=-32768; limits[1]=-32767; limits[2]=-1025; limits[3]=-6;
        limits[4]=-2; limits[5]=-1; limits[6]=0; limits[7]=1; limits[8]=2;
        limits[9]=5; limits[10]=1024; limits[11]=32766; limits[12]=32767;
        repeat(4) @(negedge clk);
        for(i=0;i<13;i=i+1) for(j=0;j<13;j=j+1) begin
            trial(8,limits[i],limits[j]); trial(9,limits[i],limits[j]);
        end
        for(i=0;i<512;i=i+1) begin
            lhs=prng[15:0]; rhs=prng[31:16];
            trial(8,lhs,rhs); trial(9,lhs,rhs);
            case(i%7)
              0:opcode=3; 1:opcode=4; 2:opcode=10; 3:opcode=11;
              4:opcode=12; 5:opcode=13; default:opcode=14;
            endcase
            trial(opcode,lhs,rhs);
        end
        for(i=0;i<256;i=i+1) if(i==0 || i>14) begin
            put(0,{i[7:0],8'hff});execute(1);
            if(car!==7'h7f || ram_we || ir!==i[7:0]) $fatal(1,"illegal opcode");
            illegal=illegal+1;
        end
        // PC wraps on FF, RAM accepts stores to the full address range.
        entry=8'hff; put('hff,'h02f0);put('hf0,'hbeef);put(0,'h01ff);
        put(1,'h02ff); put(2,'h0700);execute(0);
        if(acc!=='hbeef || pc!==2 || br!=='hbeef) $fatal(1,"wraparound");
        // Reset immediately before a STORE. The in-flight write must be cancelled.
        entry=0; put(0,'h01f0);put('hf0,'hace1);load=0;reset=0;tick=1;
        repeat(11) @(negedge clk);
        if(car!==7'h0a || !ram_we) $fatal(1,"bad reset timing");
        reset=1;@(negedge clk);@(negedge clk);
        put(0,'h02f0);put(1,'h0700);execute(0);
        if(acc!=='hace1) $fatal(1,"reset failed to inhibit write");
        $display("STRESS_PASS cases=%0d mul=%0d div=%0d div0=%0d illegal=%0d stalled_clocks=%0d",
                 tests,muls,divs,divzero,illegal,stalls);
        $finish;
    end
endmodule
