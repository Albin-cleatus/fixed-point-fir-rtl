// Self-contained on-chip trial. Golden ROM is generated independently in Python.
// Simulation controls: FAULT=1 corrupts expected data; STALL_OUTPUT=1 blocks retirement.
module fir_bist #(parameter FAULT=0, parameter ROM_FILE="fpga/vectors/golden.hex", parameter STALL_OUTPUT=0)(
    input wire clk,rst,
    output reg done,fail,timeout,
    output reg [8:0] retired,
    output wire running
);
    reg [49:0] rom [0:255];
    initial $readmemh(ROM_FILE,rom);
    reg [8:0] sent;
    reg [12:0] cycles;
    reg [1:0] drain_cycles;
    wire vin=!rst && !done && sent<9'd256;
    wire rin,vout;
    wire rout=!rst && !done && !STALL_OUTPUT && cycles[1:0]!=2'b11;
    wire signed [15:0] sample=rom[sent[7:0]][49:34];
    wire signed [33:0] expect_raw=rom[retired[7:0]][33:0] ^
                                   ((FAULT!=0 && retired==0)?34'd1:34'd0);
    wire signed [33:0] expect_scaled=expect_raw>>>15;
    wire signed [15:0] result;
    wire signed [33:0] raw;
    assign running=!rst && !done;
    fir4_pipeline dut(clk,rst,vin,rin,sample,vout,rout,result,raw);

    always @(posedge clk) begin
        if(rst) begin
            done<=0; fail<=0; timeout<=0; sent<=0; retired<=0; cycles<=0; drain_cycles<=0;
        end else if(!done) begin
            cycles<=cycles+1'b1;
            if(vin && rin) sent<=sent+1'b1;
            if(cycles==13'd4095) begin
                done<=1; fail<=1; timeout<=1;
            end else if(retired==9'd256) begin
                // Require a quiet drain interval before asserting PASS.
                if(vout!==1'b0) begin done<=1; fail<=1; end
                else if(drain_cycles==2'd2) begin
                    done<=1;
                    if(sent!=9'd256) fail<=1;
                end else drain_cycles<=drain_cycles+1'b1;
            end else if(vout && rout) begin
                if(retired>=9'd256 || retired>=sent ||
                   (raw==expect_raw && result==expect_scaled[15:0])!==1'b1) begin
                    done<=1; fail<=1;
                end else begin
                    retired<=retired+1'b1;
                end
            end
        end
    end
endmodule
