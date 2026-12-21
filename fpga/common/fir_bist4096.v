// 4096 x 35-bit synchronous read ROM; 16-bit sample + 19-bit exact weighted sum.
// The low 12 raw bits are identically zero for this coefficient set.
// One transaction at a time simplifies board diagnostics and encourages block RAM inference.
module fir_bist4096 #(parameter FAULT=0, parameter HANG=0,
    parameter ROM_FILE="fpga/vectors/golden4096.hex")(
    input wire clk,rst,
    output reg done,fail,timeout,
    output reg [12:0] retired,
    output wire running
);
    reg [34:0] rom[0:4095];
    initial $readmemh(ROM_FILE,rom);
    reg [34:0] word;
    reg [1:0] phase;
    localparam FETCH=2'd0,SEND=2'd1,WAIT_OUT=2'd2,DRAIN=2'd3;
    reg [1:0] drain_cycles;
    reg [17:0] cycles;
    wire vin=!rst&&!done&&phase==SEND;
    wire rin,vout;
    wire rout=!rst&&!done&&phase==WAIT_OUT&&cycles[1:0]!=2'b11&&(HANG==0);
    wire signed [15:0] sample=word[34:19];
    wire signed [18:0] weight=word[18:0];
    wire signed [33:0] expected_raw=($signed({{15{weight[18]}},weight})<<<12) ^
        ((FAULT!=0&&retired==0)?34'd1:34'd0);
    wire signed [33:0] scaled=expected_raw>>>15;
    wire signed [15:0] y;
    wire signed [33:0] raw;
    fir4_pipeline dut(clk,rst,vin,rin,sample,vout,rout,y,raw);
    assign running=!rst&&!done;
    // No reset on memory data register: conventional synchronous ROM inference.
    always @(posedge clk) if(!rst&&!done&&phase==FETCH) word<=rom[retired[11:0]];
    always @(posedge clk) begin
        if(rst) begin
            retired<=0;done<=0;fail<=0;timeout<=0;cycles<=0;phase<=FETCH;drain_cycles<=0;
        end else if(!done) begin
            cycles<=cycles+1'b1;
            if(cycles==18'd131071) begin done<=1;fail<=1;timeout<=1;end
            else case(phase)
                FETCH: phase<=SEND;
                SEND: if(vin&&rin) phase<=WAIT_OUT;
                WAIT_OUT: if(vout&&rout) begin
                    // First vector is a known impulse (16384): an unloaded, all-zero
                    // ROM would otherwise match an all-zero output and pass.
                    if((raw==expected_raw && y==scaled[15:0] &&
                        (retired!=0 || sample==16'sd16384))!==1'b1) begin done<=1;fail<=1;end
                    else begin
                        retired<=retired+1'b1;
                        if(retired==13'd4095) phase<=DRAIN;
                        else phase<=FETCH;
                    end
                end
                DRAIN: begin
                    if(vout!==1'b0) begin done<=1;fail<=1;end
                    else if(drain_cycles==2'd2) done<=1;
                    else drain_cycles<=drain_cycles+1'b1;
                end
                default: begin done<=1;fail<=1;end
            endcase
        end
    end
endmodule
