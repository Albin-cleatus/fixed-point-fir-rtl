`timescale 1ns/1ps
module bist_tb;
    reg clk=0; always #5 clk=~clk;
    reg rst=1;
    wire d0,f0,t0,r0,d1,f1,t1,r1;
    wire [8:0] n0,n1;
    fir_bist good(clk,rst,d0,f0,t0,n0,r0);
    fir_bist #(.FAULT(1)) bad(clk,rst,d1,f1,t1,n1,r1);
    wire d2,f2,t2,r2;
    wire [8:0] n2;
    fir_bist #(.STALL_OUTPUT(1)) blocked(clk,rst,d2,f2,t2,n2,r2);
    wire d3,f3,t3,r3;
    wire [8:0] n3;
    fir_bist unknown_word(clk,rst,d3,f3,t3,n3,r3);
    wire d4,f4,t4,r4;
    wire [8:0] n4;
    fir_bist unknown_drain(clk,rst,d4,f4,t4,n4,r4);
    integer trial,cycles;
    initial begin
        for(trial=0;trial<2;trial=trial+1) begin
            @(negedge clk); rst=1;
            repeat(3) @(posedge clk);
            @(negedge clk);
            // A corrupted/uninitialized reference bit must not count as a match.
            unknown_word.rom[0][0]=1'bx;
            rst=0;
            cycles=0;
            while(!(d0&&d1&&d2&&d3&&d4) && cycles<4200) begin
                @(negedge clk); cycles=cycles+1;
                if(n4==9'd256 && !d4) force unknown_drain.vout=1'bx;
            end
            release unknown_drain.vout;
            if({d0,f0,t0,r0}!==4'b1000 || n0!==9'd256) $fatal(1,"BIST positive control");
            if({d1,f1,t1,r1}!==4'b1100 || n1!==9'd0) $fatal(1,"BIST negative control");
            if({d2,f2,t2,r2}!==4'b1110 || n2!==9'd0) $fatal(1,"BIST watchdog negative control");
            if({d4,f4,t4,r4}!==4'b1100 || n4!==9'd256) $fatal(1,"unknown-drain control");
            if({d3,f3,t3,r3}!==4'b1100 || n3!==9'd0) $fatal(1,"BIST unknown-word negative control");
            $display("PASS BIST trial=%0d normal_count=%0d injected_fault_detected=%0d watchdog_detected=%0d unknown_word_detected=1 unknown_drain_detected=1 cycles=%0d",trial,n0,f1,t2,cycles);
            repeat(5) @(negedge clk);
            if({d0,f0,t0,r0}!==4'b1000 || n0!==9'd256 || {d1,f1,t1,r1}!==4'b1100 || {d2,f2,t2,r2}!==4'b1110 || {d3,f3,t3,r3}!==4'b1100 || n3!==9'd0 || {d4,f4,t4,r4}!==4'b1100 || n4!==9'd256) $fatal(1,"non-sticky status");
        end
        $finish;
    end
endmodule
