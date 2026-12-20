`timescale 1ns/1ps
// Exercise the actual board wrapper through its external clock/key/LED ports.
module de2_top_tb;
    reg CLOCK_50=0, KEY0=1;
    always #10 CLOCK_50=~CLOCK_50;
    wire [10:0] LEDR;
    wire [1:0] LEDG;
    de2_top dut(CLOCK_50,KEY0,LEDR,LEDG);

    task automatic tick;
        @(posedge CLOCK_50); #1;
    endtask

    task automatic press_key;
        begin
            // Assert reset between rising clock edges, as on the board.
            @(negedge CLOCK_50); #3; KEY0=0; #1;
            if(LEDG[1]!==1'b0) $fatal(1,"Reset did not asynchronously mask running LED");
            repeat(2) tick();
            if(LEDR!==11'b0 || LEDG!==2'b00) $fatal(1,"Reset did not clear board status");
        end
    endtask

    task automatic release_key;
        begin
            @(negedge CLOCK_50); #3; KEY0=1;
            tick();
            if(LEDG!==2'b00 || LEDR!==11'b0) $fatal(1,"Reset released too early");
            tick();
            if(LEDG!==2'b10 || LEDR!==11'b0) $fatal(1,"Reset did not release on second clock");
        end
    endtask

    task automatic verify_pass;
        integer cycles;
        begin
            cycles=0;
            while(LEDG===2'b10 && cycles<20000) begin
                tick();
                cycles=cycles+1;
                if(LEDR[10:9]!==2'b00) $fatal(1,"Board wrapper reports failure or timeout");
            end
            if(cycles!=16388 || LEDG!==2'b01 || LEDR!==11'h100)
                $fatal(1,"Board PASS/count mapping incorrect: LEDs=%b/%b cycles=%0d",LEDG,LEDR,cycles);
            repeat(8) begin
                tick();
                if(LEDG!==2'b01 || LEDR!==11'h100)
                    $fatal(1,"Board success LEDs are not sticky");
            end
            $display("PASS board wrapper: 4096 retirements, PASS LED, no FAIL/timeout, cycles=%0d",cycles);
        end
    endtask

    // Simulation-only fault injection below verifies the wrapper's failure
    // and timeout LED wiring. It does not change any programmed board logic.
    task automatic verify_failure(input [10:0] expected_red, input integer bound);
        integer cycles;
        begin
            cycles=0;
            while(LEDG===2'b10 && cycles<bound) begin
                tick();
                cycles=cycles+1;
            end
            if(LEDG!==2'b00 || LEDR!==expected_red)
                $fatal(1,"Board negative-control LED mapping failed: %b/%b",LEDG,LEDR);
            repeat(8) begin
                tick();
                if(LEDG!==2'b00 || LEDR!==expected_red)
                    $fatal(1,"Board failure LEDs are not sticky");
            end
            $display("PASS board negative control: LEDR=%b LEDG=%b cycles=%0d",LEDR,LEDG,cycles);
        end
    endtask

    initial begin
        press_key();
        release_key();
        repeat(200) tick();
        if(LEDG!==2'b10 || LEDR[7:0]===8'd0)
            $fatal(1,"No visible progress before interrupted run");
        press_key();
        release_key();
        verify_pass();
        press_key();
        release_key();
        verify_pass();

        // Corrupt the first expected weighted sum, not its input sample.
        press_key();
        dut.test.rom[0][0]=~dut.test.rom[0][0];
        release_key();
        verify_failure(11'h200,32);
        press_key();
        dut.test.rom[0][0]=~dut.test.rom[0][0];

        // Block all retirements so the DUT watchdog must reach timeout.
        force dut.test.rout=1'b0;
        release_key();
        verify_failure(11'h600,132000);
        press_key();
        release dut.test.rout;
        release_key();
        verify_pass();
        $display("PASS board reset synchronizer, mid-test abort, repeated LED status and negative controls");
        $finish;
    end

    initial begin
        #5000000;
        $fatal(1,"Board wrapper test watchdog");
    end
endmodule
