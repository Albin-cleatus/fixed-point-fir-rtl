`timescale 1ns/1ps
module pipeline_tb;
    reg clk=0; always #5 clk=~clk;
    reg rst=1,vin=0,rout=0;
    reg signed [15:0] x=0;
    wire rin,vout;
    wire signed [15:0] y;
    wire signed [33:0] raw;
    fir4_pipeline dut(clk,rst,vin,rin,x,vout,rout,y,raw);
    reg [49:0] rom[0:255];
    integer sent,received,i,cycles,round;
    reg stalled;
    reg signed [33:0] heldraw;
    reg signed [15:0] heldy;
    reg [31:0] prng=32'hc001beef;
    reg signed [33:0] expected,scaled;
    task reset_stream;
        begin
            @(negedge clk); rst=1; vin=0; rout=0;
            repeat(2) @(posedge clk);
            @(negedge clk); rst=0; sent=0; received=0; stalled=0;
        end
    endtask
    initial begin
        $readmemh("fpga/vectors/golden.hex",rom);
        // Reset with two occupied stages under backpressure.
        reset_stream;
        vin=1; x=16'sd12345; rout=0;
        @(posedge clk); if(!rin) $fatal(1,"first accept");
        @(negedge clk); x=-16'sd2222;
        @(posedge clk); if(!rin) $fatal(1,"second accept");
        @(negedge clk); #1; if(rin || !vout) $fatal(1,"not full");
        reset_stream;
        #1; if(vout) $fatal(1,"reset did not flush");
        for(round=0;round<6;round=round+1) begin
            reset_stream;
            cycles=0;
            while(received<256 && cycles<10000) begin
                // First round continuously ready/valid, others randomized stalls.
                prng={prng[30:0],prng[31]^prng[21]^prng[1]^prng[0]};
                vin=(sent<256) && (vin || round==0 || prng[0] || prng[2]);
                if(sent<256) x=rom[sent][49:34];
                rout=(round==0 || prng[4] || prng[7]);
                @(posedge clk);
                if(stalled && (!vout || raw!==heldraw || y!==heldy))
                    $fatal(1,"output changed during stall");
                stalled=vout&&!rout; heldraw=raw; heldy=y;
                if(vout && rout) begin
                    if(received>=sent) $fatal(1,"spurious output");
                    expected=rom[received][33:0]; scaled=expected>>>15;
                    if(raw!==expected || y!==scaled[15:0]) $fatal(1,"oracle mismatch round %0d index %0d",round,received);
                    received=received+1;
                end
                if(vin && rin) begin sent=sent+1; vin<=0; end
                cycles=cycles+1;
                @(negedge clk);
            end
            if(sent!=256 || received!=256) $fatal(1,"incomplete stream");
            if(round==0 && cycles!=258) $fatal(1,"throughput/latency mismatch %0d",cycles);
            vin=0; rout=1;
            repeat(3) begin @(posedge clk); if(vout) $fatal(1,"extra output"); end
            $display("PASS pipeline round=%0d samples=%0d cycles=%0d",round,received,cycles);
        end
        $finish;
    end
endmodule
