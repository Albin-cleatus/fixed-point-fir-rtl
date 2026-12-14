`timescale 1ns/1ps
module pipeline_stress_tb;
    reg clk=0;always #5 clk=~clk;
    reg rst=1,vin=0,rout=0;
    reg signed [15:0] x=0;
    wire rin,vout;
    wire signed [15:0] y;
    wire signed [33:0] raw;
    fir4_pipeline dut(clk,rst,vin,rin,x,vout,rout,y,raw);
    reg [49:0] rom[0:102399];
    reg [31:0] prng=32'hb7e15163;
    integer epoch,sent,received,cycles,total=0;
    integer gaps=0,stalls=0,full=0,duplex=0,rails=0,longstalls=0,streak=0,occupancy;
    reg held;
    reg signed [33:0] heldraw,expected,scaled;
    reg signed [15:0] heldy;
    initial begin
        $readmemh("build/stress.hex",rom);
        for(epoch=0;epoch<25;epoch=epoch+1) begin
            @(negedge clk);rst=1;vin=0;rout=0;
            repeat(2) @(posedge clk);
            @(negedge clk);rst=0;sent=0;received=0;cycles=0;held=0;streak=0;
            while(received<4096 && cycles<50000) begin
                prng={prng[30:0],prng[31]^prng[21]^prng[1]^prng[0]};
                vin=(sent<4096)&&(vin||epoch==0||prng[0]||prng[2]);
                if(sent<4096) x=rom[epoch*4096+sent][49:34];
                rout=(epoch==0)||((cycles%1024>=64)&&(prng[4]||prng[7]));
                @(posedge clk);
                occupancy=sent-received;
                if(occupancy<0||occupancy>2) $fatal(1,"occupancy bound");
                if(held && (vout!==1'b1||raw!==heldraw||y!==heldy)) $fatal(1,"stall stability");
                held=vout&&!rout; heldraw=raw;heldy=y;
                if(!vin&&sent<4096) gaps=gaps+1;
                if(held) begin stalls=stalls+1;streak=streak+1;if(streak==32) longstalls=longstalls+1;end
                else streak=0;
                if(occupancy==2&&!rin) full=full+1;
                if(vin&&rin&&vout&&rout) duplex=duplex+1;
                if(vout&&rout) begin
                    if(received>=sent) $fatal(1,"unexpected output");
                    expected=rom[epoch*4096+received][33:0];scaled=expected>>>15;
                    if(raw!==expected||y!==scaled[15:0]) $fatal(1,"oracle mismatch %0d/%0d",epoch,received);
                    received=received+1;total=total+1;
                end
                if(vin&&rin) begin
                    if(x==16'sh8000||x==16'sh7fff) rails=rails+1;
                    sent=sent+1;vin<=0;
                end
                cycles=cycles+1;
                @(negedge clk);
            end
            if(sent!=4096||received!=4096) $fatal(1,"incomplete epoch");
            if(epoch==0&&cycles!=4098) $fatal(1,"throughput %0d",cycles);
            vin=0;rout=1;
            repeat(3) begin @(posedge clk);if(vout) $fatal(1,"duplicate");end
            $display("PASS stress epoch=%0d outputs=%0d cycles=%0d",epoch,received,cycles);
        end
        if(total!=102400||!gaps||!stalls||!full||!duplex||!rails||!longstalls) $fatal(1,"coverage gate");
        $display("PASS stress total=%0d functional_bins=6/6 gaps=%0d stalls=%0d full=%0d simultaneous=%0d rails=%0d long_stall_episodes=%0d",total,gaps,stalls,full,duplex,rails,longstalls);
        $finish;
    end
endmodule
