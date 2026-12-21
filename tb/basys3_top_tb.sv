`timescale 1ns/1ps
// Board wrapper through its pins: power-on run, btnC re-run, bad and empty ROM.
module basys3_top_tb;
    reg clk=0; always #5 clk=~clk;
    reg btnC=0;
    wire [15:0] led;
    basys3_top #(.ROM_FILE("fpga/vectors/golden4096.hex")) dut(clk,btnC,led);
    integer i;
    reg [34:0] first_word;

    task automatic run_to_end;
        integer n;
        begin
            repeat(4) @(posedge clk);
            n=0;
            while(led[14]===1'b1 && n<140000) begin @(posedge clk); n=n+1; end
            #1;
        end
    endtask
    task automatic press;
        begin
            @(negedge clk); btnC=1;
            repeat(3) @(posedge clk); #1;
            if(led[15:14]!==2'b00 || led[10:0]!==11'b0) $fatal(1,"btnC did not clear status");
            @(negedge clk); btnC=0;
        end
    endtask
    task automatic expect_pass;
        if(led[15:14]!==2'b10 || led[10:0]!==11'h100) $fatal(1,"expected PASS, led=%b",led);
    endtask
    task automatic expect_fail;
        if(led[15:14]!==2'b00 || led[10:0]!==11'h200) $fatal(1,"expected FAIL with zero retirements, led=%b",led);
    endtask

    initial begin
        run_to_end(); expect_pass();              // no button press needed
        press(); run_to_end(); expect_pass();
        press(); first_word=dut.test.rom[0]; dut.test.rom[0][0]=~dut.test.rom[0][0];
        run_to_end(); expect_fail();
        press(); dut.test.rom[0]=first_word;
        run_to_end(); expect_pass();
        press(); force dut.test.rout=1'b0;
        run_to_end();
        if(led[15:14]!==2'b00 || led[10:0]!==11'h600)
            $fatal(1,"expected watchdog FAIL and timeout, led=%b",led);
        press(); release dut.test.rout;
        run_to_end(); expect_pass();
        press(); for(i=0;i<4096;i=i+1) dut.test.rom[i]=35'd0;  // ROM never loaded
        run_to_end(); expect_fail();
        repeat(8) begin @(posedge clk); #1; expect_fail(); end
        $display("PASS basys3 wrapper: power-on, re-run, bad vector, watchdog, recovery, empty ROM");
        $finish;
    end
    initial begin
        #5000000; $fatal(1,"Basys 3 wrapper test watchdog");
    end
endmodule
