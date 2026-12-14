// Target ONLY original DE2 EP2C35F672C6. Press KEY0 after programming.
module de2_top(input wire CLOCK_50,KEY0, output wire [10:0] LEDR, output wire [1:0] LEDG);
    // Asynchronous assertion, two-clock synchronous release.
    reg [1:0] reset_sync;
    always @(posedge CLOCK_50 or negedge KEY0)
        if(!KEY0) reset_sync<=2'b00;
        else reset_sync<={reset_sync[0],1'b1};
    wire rst=!reset_sync[1];
    wire done,fail,timeout,running;
    wire [12:0] retired;
    fir_bist4096 test(CLOCK_50,rst,done,fail,timeout,retired,running);
    // LEDR8 indicates full 4096 retirement; LEDR[7:0] displays modulo-256 progress.
    assign LEDR={timeout,fail,retired[12],retired[7:0]};
    assign LEDG={running,done&&!fail};
endmodule
