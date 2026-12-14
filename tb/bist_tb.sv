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
    integer trial,cycles;
    initial begin
        for(trial=0;trial<2;trial=trial+1) begin
            @(negedge clk); rst=1;
            repeat(3) @(posedge clk);
            @(negedge clk); rst=0;
            cycles=0;
            while(!(d0&&d1&&d2) && cycles<4200) begin @(negedge clk); cycles=cycles+1; end
            if(!d0 || f0 || t0 || n0!=256 || r0) $fatal(1,"BIST positive control");
            if(!d1 || !f1 || t1 || n1!=0 || r1) $fatal(1,"BIST negative control");
            if(!d2 || !f2 || !t2 || n2!=0 || r2) $fatal(1,"BIST watchdog negative control");
            $display("PASS BIST trial=%0d normal_count=%0d injected_fault_detected=%0d watchdog_detected=%0d cycles=%0d",trial,n0,f1,t2,cycles);
            repeat(5) @(negedge clk);
            if(n0!=256 || !d0 || f0 || !f1 || !d2 || !f2 || !t2) $fatal(1,"non-sticky status");
        end
        $finish;
    end
endmodule
