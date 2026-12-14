// Two elastic stages. Signed Q1.15, fixed [1,3,3,1]/8 coefficients.
// Verilog-2001 subset for legacy Quartus. One accepted sample per clock when unstalled.
module fir4_pipeline(
    input wire clk, rst, in_valid,
    output wire in_ready,
    input wire signed [15:0] in_sample,
    output wire out_valid,
    input wire out_ready,
    output reg signed [15:0] out_sample,
    output reg signed [33:0] out_raw
);
    reg signed [15:0] z1,z2,z3;
    reg signed [16:0] a,b;
    reg v1,v2;
    wire r2 = !v2 || out_ready;
    wire r1 = !v1 || r2;
    assign in_ready = !rst && r1;
    assign out_valid = !rst && v2;
    wire signed [18:0] ae={{2{a[16]}},a};
    wire signed [18:0] be={{2{b[16]}},b};
    wire signed [18:0] sum=(ae+be)+(be<<<1);
    wire signed [33:0] ext={{15{sum[18]}},sum};
    wire signed [33:0] raw=ext<<<12;
    wire signed [33:0] quantized=raw>>>15;

    always @(posedge clk) begin
        if(rst) begin
            z1<=0; z2<=0; z3<=0; a<=0; b<=0;
            v1<=0; v2<=0; out_raw<=0; out_sample<=0;
        end else begin
            if(r2) begin
                v2<=v1;
                if(v1) begin
                    out_raw<=raw;
                    out_sample<=quantized[15:0];
                end
            end
            if(r1) begin
                v1<=in_valid;
                if(in_valid) begin
                    a<=$signed({in_sample[15],in_sample})+$signed({z3[15],z3});
                    b<=$signed({z1[15],z1})+$signed({z2[15],z2});
                    z3<=z2; z2<=z1; z1<=in_sample;
                end
            end
        end
    end
endmodule
