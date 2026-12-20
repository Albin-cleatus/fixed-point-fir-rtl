// Reset/stall safety property for bounded checking and temporal induction.
// Not an arithmetic equivalence, no-drop or liveness proof.
module pipeline_protocol(
    input wire clk,rst,in_valid,out_ready,
    input wire signed [15:0] in_sample,
    output wire ok
);
    wire in_ready,out_valid;
    wire signed [15:0] out_sample;
    wire signed [33:0] out_raw;
    fir4_pipeline dut(clk,rst,in_valid,in_ready,in_sample,out_valid,out_ready,out_sample,out_raw);
    reg past_reset,past_stall;
    reg signed [15:0] held_sample;
    reg signed [33:0] held_raw;
    always @(posedge clk) begin
        past_reset <= rst;
        past_stall <= !rst && out_valid && !out_ready;
        held_sample <= out_sample;
        held_raw <= out_raw;
    end
    assign ok = (!rst || (!in_ready && !out_valid)) &&
                (!past_reset || (!out_valid && (rst || in_ready))) &&
                (!past_stall || rst || (out_valid && out_sample==held_sample && out_raw==held_raw));
endmodule
