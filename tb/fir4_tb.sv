`timescale 1ns/1ps
module fir4_tb;
    reg clk=0;
    always #5 clk=~clk;
    reg rst=1,in_valid=0,out_ready=0;
    reg signed [15:0] in_sample=0;
    wire r0,r1,v0,v1;
    wire signed [15:0] y0,y1;
    wire signed [33:0] w0,w1;
    fir4 #(.OPT(0)) baseline(clk,rst,in_valid,r0,in_sample,v0,out_ready,y0,w0);
    fir4 #(.OPT(1)) optimized(clk,rst,in_valid,r1,in_sample,v1,out_ready,y1,w1);
    integer fd,n,cycle=0;
    integer r,v,q,s,er,ev,es,ew;
    string path;
    initial begin
        if(!$value$plusargs("vectors=%s",path)) path="build/vectors.txt";
        fd=$fopen(path,"r");
        if(!fd) $fatal(1,"Cannot open %s",path);
        if($test$plusargs("vcd")) begin
            $dumpfile("build/fir4.vcd"); $dumpvars(0,fir4_tb);
        end
        @(posedge clk);
        while(!$feof(fd)) begin
            n=$fscanf(fd,"%d %d %d %d %d %d %d %d\n",r,v,q,s,er,ev,es,ew);
            if(n==-1) begin end
            else if(n!=8) $fatal(1,"Malformed row %0d",cycle);
            else begin
                @(negedge clk);
                rst=r; in_valid=v; out_ready=q; in_sample=s;
                #1;
                if(r0!==er[0] || r1!==er[0] || v0!==ev[0] || v1!==ev[0])
                    $fatal(1,"Handshake mismatch at cycle %0d",cycle);
                if(ev && ($signed(y0)!==es || $signed(y1)!==es ||
                           $signed(w0)!==ew || $signed(w1)!==ew))
                    $fatal(1,"Data mismatch cycle %0d expected %0d/%0d got %0d/%0d and %0d/%0d",
                        cycle,es,ew,y0,w0,y1,w1);
                @(posedge clk); cycle=cycle+1;
            end
        end
        $fclose(fd);
        if(cycle<100) $fatal(1,"Insufficient vectors");
        $display("PASS: both RTL implementations match oracle for %0d cycles",cycle);
        $finish;
    end
endmodule
