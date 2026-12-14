// Exhaustive combinational equivalence target; not a sequential protocol proof.
module math_miter(
    input wire signed [15:0] x0,x1,x2,x3,
    output wire ok
);
    wire signed [33:0] a,b;
    fir_math #(.OPT(0)) direct(x0,x1,x2,x3,a);
    fir_math #(.OPT(1)) optimized(x0,x1,x2,x3,b);
    assign ok=(a==b);
endmodule
