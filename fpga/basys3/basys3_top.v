// Digilent Basys 3 (XC7A35T-1CPG236C), 100 MHz. Self-test starts after
// configuration; press btnC to re-run.
module basys3_top #(parameter ROM_FILE="build/basys3/golden4096.mem")(
    input wire clk, btnC, output wire [15:0] led
);
    // btnC is high when pressed. Asynchronous assert, synchronous release.
    (* ASYNC_REG="TRUE" *) reg [1:0] reset_sync = 2'b00;
    always @(posedge clk or posedge btnC)
        if(btnC) reset_sync<=2'b00;
        else reset_sync<={reset_sync[0],1'b1};
    wire rst=!reset_sync[1];

    reg [26:0] beat = 27'd0;
    always @(posedge clk) beat<=beat+1'b1;

    wire done,fail,timeout,running;
    wire [12:0] retired;
    fir_bist4096 #(.ROM_FILE(ROM_FILE)) test(clk,rst,done,fail,timeout,retired,running);

    // 15 PASS, 14 running, 11 clock alive, 10 timeout, 9 FAIL,
    // 8 all 4096 retired, 7:0 progress modulo 256.
    assign led={done&&!fail,running,2'b00,beat[26],timeout,fail,retired[12],retired[7:0]};
endmodule
