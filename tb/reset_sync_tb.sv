`timescale 1ns/1ps

module reset_sync_tb;

    logic clk;
    logic arst_n;
    logic srst_n;

    reset_sync dut (
        .clk(clk),
        .arst_n(arst_n),
        .srst_n(srst_n)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        arst_n = 0;

        $display("Starting reset synchronizer test");

        // Check asynchronous reset assertion
        #2;
        if (srst_n !== 1'b0)
            $fatal(1, "FAIL: Reset did not assert asynchronously");

        $display("PASS: Asynchronous reset assertion");

        // Release reset between clock edges
        #10;
        arst_n = 1;

        // First rising edge: output must remain in reset
        @(posedge clk);
        #1;
        if (srst_n !== 1'b0)
            $fatal(1, "FAIL: Reset released after only one clock edge");

        $display("PASS: Reset remains active after first clock edge");

        // Second rising edge: reset should be released
        @(posedge clk);
        #1;
        if (srst_n !== 1'b1)
            $fatal(1, "FAIL: Reset did not release after two clock edges");

        $display("PASS: Reset released after two clock edges");

        // Check asynchronous assertion again
        #2;
        arst_n = 0;
        #1;

        if (srst_n !== 1'b0)
            $fatal(1, "FAIL: Reset did not assert asynchronously again");

        $display("PASS: Asynchronous reset reassertion");

        $display("FINAL RESULT: RESET SYNCHRONIZER TEST PASSED");
        $finish;
    end

endmodule
