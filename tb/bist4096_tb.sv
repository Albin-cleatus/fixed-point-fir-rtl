`timescale 1ns/1ps
module bist4096_tb;
    reg clk=0;always #5 clk=~clk;
    reg rst=1;
    wire d0,f0,t0,r0,d1,f1,t1,r1,d2,f2,t2,r2;
    wire [12:0] n0,n1,n2;
    fir_bist4096 good(clk,rst,d0,f0,t0,n0,r0);
    fir_bist4096 #(.FAULT(1)) bad(clk,rst,d1,f1,t1,n1,r1);
    fir_bist4096 #(.HANG(1)) hung(clk,rst,d2,f2,t2,n2,r2);
    wire d3,f3,t3,r3;
    wire [12:0] n3;
    fir_bist4096 unknown_word(clk,rst,d3,f3,t3,n3,r3);
    wire d4,f4,t4,r4;
    wire [12:0] n4;
    fir_bist4096 unknown_drain(clk,rst,d4,f4,t4,n4,r4);
    integer trial,cycles,goodcycles;
    initial begin
        for(trial=0;trial<2;trial=trial+1) begin
            @(negedge clk);rst=1;
            repeat(3) @(posedge clk);
            @(negedge clk);
            unknown_word.rom[0][0]=1'bx;
            rst=0;cycles=0;goodcycles=0;
            while(!(d0&&d1&&d2&&d3&&d4)&&cycles<132000) begin
                @(negedge clk);cycles=cycles+1;
                if(d0&&goodcycles==0) goodcycles=cycles;
                if(n4==13'd4096 && !d4) force unknown_drain.vout=1'bx;
            end
            release unknown_drain.vout;
            if({d0,f0,t0,r0}!==4'b1000||n0!==13'd4096) $fatal(1,"positive control");
            if({d1,f1,t1,r1}!==4'b1100||n1!==13'd0) $fatal(1,"fault control");
            if({d2,f2,t2,r2}!==4'b1110||n2!==13'd0) $fatal(1,"watchdog control");
            if({d4,f4,t4,r4}!==4'b1100 || n4!==13'd4096) $fatal(1,"unknown-drain control");
            if({d3,f3,t3,r3}!==4'b1100 || n3!==13'd0) $fatal(1,"unknown-word control");
            if(goodcycles!=16388) $fatal(1,"Expected three additional drain cycles, got %0d",goodcycles);
            repeat(5) @(negedge clk);
            if({d0,f0,t0,r0}!==4'b1000 || n0!==13'd4096 || {d1,f1,t1,r1}!==4'b1100 || {d2,f2,t2,r2}!==4'b1110 || {d3,f3,t3,r3}!==4'b1100 || n3!==13'd0 || {d4,f4,t4,r4}!==4'b1100 || n4!==13'd4096) $fatal(1,"non-sticky status");
            $display("PASS extended BIST trial=%0d outputs=%0d good_cycles=%0d fault_detected=1 watchdog_detected=1 unknown_word_detected=1 unknown_drain_detected=1 timeout_cycles=%0d",trial,n0,goodcycles,cycles);
        end
        $finish;
    end
endmodule
