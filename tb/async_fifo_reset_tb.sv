`timescale 1ns/1ps

module async_fifo_reset_tb;

    logic wr_clk = 0;
    logic rd_clk = 0;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    integer errors = 0;

    async_fifo dut (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .full(full),
        .empty(empty)
    );

    // Independent clocks
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // Write task
    task automatic write_one(input logic [7:0] data);
        begin
            wait (full == 0);

            @(negedge wr_clk);
            wr_data = data;
            wr_en = 1;

            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    initial begin

        $dumpfile("waveforms/async_fifo_reset.vcd");
        $dumpvars(0, async_fifo_reset_tb);

        $display("================================");
        $display("ASYNC FIFO RESET VERIFICATION");
        $display("================================");

        // STEP 1: Initial reset
        $display("\nSTEP 1: Initial reset");

        #30;
        rst_n = 1;

        // Wait for reset synchronization
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);

        #1;

        if (empty && !full)
            $display("PASS: Initial FIFO reset state");
        else begin
            $display("FAIL: Initial reset state");
            errors = errors + 1;
        end

        // STEP 2: Write data before resetting
        $display("\nSTEP 2: Write data before reset");

        write_one(8'h11);
        write_one(8'h22);
        write_one(8'h33);

        repeat (4) @(posedge rd_clk);

        if (!empty)
            $display("PASS: FIFO contains data before reset");
        else begin
            $display("FAIL: FIFO should contain data");
            errors = errors + 1;
        end

        // STEP 3: Assert reset again
        $display("\nSTEP 3: Assert reset");

        @(negedge wr_clk);
        rst_n = 0;

        // Reset assertion is asynchronous
        #2;

        if ((dut.wr_ptr_bin == 0) &&
            (dut.rd_ptr_bin == 0) &&
            (full == 0) &&
            (empty == 1)) begin

            $display("PASS: Both pointers reset to zero");
            $display("PASS: FULL cleared");
            $display("PASS: EMPTY asserted");

        end
        else begin
            $display("FAIL: Reset did not clear FIFO control state");
            errors = errors + 1;
        end

        // Keep reset active
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);

        // STEP 4: Release reset
        $display("\nSTEP 4: Release reset");

        @(negedge wr_clk);
        rst_n = 1;

        // Wait for independent reset synchronization
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);

        #2;

        if ((dut.wr_ptr_bin == 0) &&
            (dut.rd_ptr_bin == 0) &&
            (full == 0) &&
            (empty == 1)) begin

            $display("PASS: FIFO recovered after reset");

        end
        else begin
            $display("FAIL: FIFO recovery after reset");
            errors = errors + 1;
        end

        // STEP 5: Reject read while empty
        $display("\nSTEP 5: Read request while empty");

        @(negedge rd_clk);
        rd_en = 1;

        @(posedge rd_clk);
        #1;

        if (dut.rd_ptr_bin == 0) begin
            $display("PASS: Read rejected while FIFO empty");
        end
        else begin
            $display("FAIL: Read pointer advanced while empty");
            errors = errors + 1;
        end

        @(negedge rd_clk);
        rd_en = 0;

        // STEP 6: Write new data after reset
        $display("\nSTEP 6: Write new data after reset");

        write_one(8'hA5);

        repeat (4) @(posedge rd_clk);

        if (!empty)
            $display("PASS: New data accepted");
        else begin
            $display("FAIL: New data not accepted");
            errors = errors + 1;
        end

        // STEP 7: Read and verify new data
        $display("\nSTEP 7: Read and verify new data");

        wait (empty == 0);

        @(negedge rd_clk);
        rd_en = 1;

        @(posedge rd_clk);
        #1;

        if (rd_data === 8'hA5) begin
            $display("PASS: Read data = %h", rd_data);
        end
        else begin
            $display("FAIL: Expected A5, got %h", rd_data);
            errors = errors + 1;
        end

        @(negedge rd_clk);
        rd_en = 0;

        repeat (4) @(posedge rd_clk);

        // Final result
        $display("\n================================");
        $display("FINAL RESET TEST RESULTS");
        $display("================================");

        $display("FULL   = %b", full);
        $display("EMPTY  = %b", empty);
        $display("ERRORS = %0d", errors);

        if ((errors == 0) && empty && !full)
            $display("FINAL RESULT: ALL RESET TESTS PASSED");
        else
            $display("FINAL RESULT: RESET TEST FAILED");

        #20;
        $finish;
    end

    // Timeout protection
    initial begin
        #10000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
