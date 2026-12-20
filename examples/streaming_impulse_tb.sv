// SPDX-License-Identifier: MIT
// Minimal ready/valid integration example with a half-scale impulse.
`timescale 1ns/1ps
module streaming_impulse_tb;
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst = 1, in_valid = 0, out_ready = 0;
    reg signed [15:0] in_sample = 0;
    wire in_ready, out_valid;
    wire signed [15:0] out_sample;
    wire signed [33:0] out_raw;

    fir4_pipeline dut(
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_ready(in_ready), .in_sample(in_sample),
        .out_valid(out_valid), .out_ready(out_ready),
        .out_sample(out_sample), .out_raw(out_raw)
    );

    integer sent, received = 0;
    reg signed [15:0] expected_sample;
    reg signed [33:0] expected_raw;
    always @(posedge clk) begin
        if (!rst && out_valid && out_ready) begin
            case (received)
                0, 3: begin expected_sample = 16'sd2048; expected_raw = 34'sd67108864; end
                1, 2: begin expected_sample = 16'sd6144; expected_raw = 34'sd201326592; end
                4:    begin expected_sample = 16'sd0;    expected_raw = 34'sd0; end
                default: $fatal(1, "Unexpected extra output");
            endcase
            if (out_sample !== expected_sample || out_raw !== expected_raw)
                $fatal(1, "Impulse mismatch at output %0d", received);
            received = received + 1;
        end
    end

    initial begin
        // Reset on rising edges; drive input away from sampling edges.
        repeat (2) @(negedge clk);
        rst = 0;
        out_ready = 1;
        for (sent = 0; sent < 5; sent = sent + 1) begin
            in_valid = 1;
            in_sample = (sent == 0) ? 16'sd16384 : 16'sd0;
            @(posedge clk);
            if (in_ready !== 1'b1)
                $fatal(1, "Unexpected backpressure in ready-sink example");
            @(negedge clk);
        end
        in_valid = 0;
        repeat (5) @(negedge clk);
        if (received != 5)
            $fatal(1, "Expected five outputs; got %0d", received);
        $display("PASS streaming impulse example: five bit-exact outputs");
        $finish;
    end
endmodule
