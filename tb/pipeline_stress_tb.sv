`timescale 1ns/1ps
module pipeline_stress_tb;
    reg clk=0; always #5 clk=~clk;
    reg rst=1, vin=0, rout=0;
    reg signed [15:0] x=0;
    wire rin,vout;
    wire signed [15:0] y;
    wire signed [33:0] raw;
    fir4_pipeline dut(clk,rst,vin,rin,x,vout,rout,y,raw);
    integer fd,n,cycle=0;
    integer r,v,q,s,er,ev,ey,ew;
    string path;
    initial begin
        if(!$value$plusargs("vectors=%s",path)) $fatal(1,"Missing vectors");
        fd=$fopen(path,"r");
        if(!fd) $fatal(1,"Cannot open %s",path);
        @(posedge clk);
        while(!$feof(fd)) begin
            n=$fscanf(fd,"%d %d %d %d %d %d %d %d\n",r,v,q,s,er,ev,ey,ew);
            if(n==-1) begin end
            else if(n!=8) $fatal(1,"Malformed row %0d",cycle);
            else begin
                @(negedge clk); rst=r; vin=v; rout=q; x=s;
                #1;
                if(rin!==er[0] || vout!==ev[0])
                    $fatal(1,"Handshake mismatch at cycle %0d",cycle);
                if(ev && ($signed(y)!==ey || $signed(raw)!==ew))
                    $fatal(1,"Data mismatch at cycle %0d expected %0d/%0d got %0d/%0d",cycle,ey,ew,y,raw);
                @(posedge clk); cycle=cycle+1;
            end
        end
        $fclose(fd);
        if(cycle<100) $fatal(1,"Insufficient vectors");
        $display("PASS V3 independent oracle: %0d cycles",cycle);
        $finish;
    end
endmodule
