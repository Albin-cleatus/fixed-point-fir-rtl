// File-driven RTL integration harness. Python independently checks every retired value.
`timescale 1ns/1ps
module file_stream_tb;
    reg clk=0;
    always #5 clk=~clk;
    reg rst=1, vin=0, rout=0;
    reg signed [15:0] x=0;
    wire rin, vout;
    wire signed [15:0] y;
    wire signed [33:0] raw;
    fir4_pipeline dut(clk,rst,vin,rin,x,vout,rout,y,raw);

    string input_path, output_path;
    integer src, dst, count, sent=0, retired=0, cycles=0, sample, scan;
    reg held=0, stalled=0;
    reg signed [15:0] held_y;
    reg signed [33:0] held_raw;
    initial begin
        if (!$value$plusargs("samples=%s",input_path) ||
            !$value$plusargs("results=%s",output_path) ||
            !$value$plusargs("count=%d",count) || count<1 || count>1000000)
            $fatal(1,"required: +samples=path +results=path +count=1..1000000");
        src=$fopen(input_path,"r");
        dst=$fopen(output_path,"w");
        if (!src || !dst) $fatal(1,"file open failed");
        repeat (2) @(posedge clk);
        while (retired<count && cycles<4*count+16) begin
            @(negedge clk);
            rst=0;
            rout=(cycles%3!=1); // deterministic stalls; source holds its pending sample
            vin=sent<count;
            if (vin && !held) begin
                scan=$fscanf(src,"%d",sample);
                if (scan!=1 || sample < -32768 || sample > 32767)
                    $fatal(1,"invalid or missing input sample %0d",sent);
                x=sample;
                held=1;
            end
            @(posedge clk);
            if (stalled && (vout!==1'b1 || y!==held_y || raw!==held_raw))
                $fatal(1,"payload changed under backpressure");
            stalled=vout&&!rout;
            held_y=y;
            held_raw=raw;
            if (vout && rout) begin
                if (retired>=sent) $fatal(1,"unexpected output");
                $fdisplay(dst,"%0d %0d",raw,y);
                retired=retired+1;
            end
            if (vin && rin) begin
                sent=sent+1;
                held=0;
            end
            cycles=cycles+1;
        end
        if (sent!=count || retired!=count) $fatal(1,"incomplete stream");
        @(negedge clk);
        vin=0; rout=1;
        repeat (3) begin
            @(posedge clk);
            if (vout!==1'b0) $fatal(1,"unexpected extra output");
        end
        $fclose(src);
        $fclose(dst);
        $display("PASS: file stream accepted=%0d retired=%0d cycles=%0d",sent,retired,cycles);
        $finish;
    end
endmodule
