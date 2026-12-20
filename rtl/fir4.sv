// Four-tap Q1.15 FIR. All arithmetic is explicitly signed.
module fir_math #(parameter OPT=0)(
    input wire signed [15:0] x0,x1,x2,x3,
    output wire signed [33:0] raw
);
    generate if (OPT==0) begin: direct
        wire signed [31:0] p0=x0*16'sd4096, p1=x1*16'sd12288,
                           p2=x2*16'sd12288, p3=x3*16'sd4096;
        wire signed [33:0] e0={{2{p0[31]}},p0}, e1={{2{p1[31]}},p1},
                           e2={{2{p2[31]}},p2}, e3={{2{p3[31]}},p3};
        assign raw=(e0+e1)+(e2+e3);
    end else begin: shiftadd
        wire signed [16:0] a=$signed({x0[15],x0})+$signed({x3[15],x3});
        wire signed [16:0] b=$signed({x1[15],x1})+$signed({x2[15],x2});
        wire signed [18:0] ae={{2{a[16]}},a}, be={{2{b[16]}},b};
        wire signed [18:0] w=(ae+be)+(be<<<1);
        wire signed [33:0] wide={{15{w[18]}},w};
        assign raw=wide<<<12;
    end endgenerate
endmodule

module fir4 #(parameter OPT=0)(
    input wire clk,rst,in_valid,
    output wire in_ready,
    input wire signed [15:0] in_sample,
    output wire out_valid,
    input wire out_ready,
    output reg signed [15:0] out_sample,
    output reg signed [33:0] out_raw
);
    reg signed [15:0] z1,z2,z3;
    reg pending_valid;
    wire signed [33:0] raw;
    wire signed [33:0] scaled=raw>>>15;
    fir_math #(.OPT(OPT)) math(in_sample,z1,z2,z3,raw);
    assign in_ready=!rst && (!pending_valid || out_ready);
    assign out_valid=!rst && pending_valid;
    always @(posedge clk) begin
        if(rst) begin
            z1<=0; z2<=0; z3<=0; pending_valid<=0; out_sample<=0; out_raw<=0;
        end else if(in_ready) begin
            pending_valid<=in_valid;
            if(in_valid) begin
                z3<=z2; z2<=z1; z1<=in_sample;
                out_sample<=scaled[15:0]; out_raw<=raw;
            end
        end
    end
endmodule
