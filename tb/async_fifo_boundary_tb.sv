`timescale 1ns/1ps

module async_fifo_boundary_tb;

    logic wr_clk = 0;
    logic rd_clk = 1;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full, empty;

    integer errors = 0;
    integer i;

    logic [4:0] saved_wr_ptr;

    async_fifo #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) dut (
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

    // Independent clocks with different rising-edge phases
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // Write one data item
    task write_data(input logic [7:0] data);
        begin
            @(negedge wr_clk);

            if (full) begin
                $display("FAIL: Unexpected FULL before writing %h", data);
                errors = errors + 1;
            end

            wr_data = data;
            wr_en = 1;

            @(posedge wr_clk);
            #1;

            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    // Read one data item and compare expected value
    task read_check(input logic [7:0] expected);
        begin
            wait(empty == 0);

            @(negedge rd_clk);
            rd_en = 1;

            @(posedge rd_clk);
            #1;

            if (rd_data === expected) begin
                $display("PASS: Expected=%h Actual=%h",
                         expected, rd_data);
            end
            else begin
                $display("FAIL: Expected=%h Actual=%h",
                         expected, rd_data);
                errors = errors + 1;
            end

            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask

    initial begin

        $dumpfile("waveforms/async_fifo_boundary.vcd");
        $dumpvars(0, async_fifo_boundary_tb);

        $display("======================================");
        $display("ASYNC FIFO BOUNDARY VERIFICATION");
        $display("======================================");

        // Reset
        #40;
        rst_n = 1;

        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);

        #2;

        if (empty && !full)
            $display("PASS: Initial FIFO state");
        else begin
            $display("FAIL: Initial FIFO state");
            errors = errors + 1;
        end

        // PHASE 1: Fill all 16 locations
        $display("\nPHASE 1: Filling FIFO with 16 entries");

        for (i = 0; i < 16; i = i + 1)
            write_data(i);

        wait(full == 1);
        #1;

        if (full)
            $display("PASS: FULL asserted after 16 writes");
        else begin
            $display("FAIL: FULL not asserted");
            errors = errors + 1;
        end

        // PHASE 2: Attempt an extra write
        $display("\nPHASE 2: Testing overflow protection");

        saved_wr_ptr = dut.wr_ptr_bin;

        @(negedge wr_clk);
        wr_data = 8'hFF;
        wr_en = 1;

        @(posedge wr_clk);
        #1;

        if (dut.wr_ptr_bin === saved_wr_ptr)
            $display("PASS: Extra write rejected");
        else begin
            $display("FAIL: Write pointer advanced while FULL");
            errors = errors + 1;
        end

        @(negedge wr_clk);
        wr_en = 0;

        // PHASE 3: Read all 16 entries
        $display("\nPHASE 3: Reading all 16 entries");

        for (i = 0; i < 16; i = i + 1)
            read_check(i);

        wait(empty == 1);
        #1;

        if (empty)
            $display("PASS: EMPTY asserted after 16 reads");
        else begin
            $display("FAIL: EMPTY not asserted");
            errors = errors + 1;
        end

        // PHASE 4: Refill after recovery
        $display("\nPHASE 4: Refilling FIFO after recovery");

        repeat (5) @(posedge wr_clk);
        #1;

        for (i = 0; i < 16; i = i + 1)
            write_data(8'h40 + i);

        wait(full == 1);
        #1;

        if (full)
            $display("PASS: FIFO became FULL again");
        else begin
            $display("FAIL: Second FULL condition");
            errors = errors + 1;
        end

        // PHASE 5: Drain the second set
        $display("\nPHASE 5: Reading second set of entries");

        for (i = 0; i < 16; i = i + 1)
            read_check(8'h40 + i);

        wait(empty == 1);
        #1;

        if (empty)
            $display("PASS: FIFO EMPTY after second drain");
        else begin
            $display("FAIL: FIFO not EMPTY after second drain");
            errors = errors + 1;
        end

        // Final report
        $display("\n======================================");
        $display("BOUNDARY TEST RESULTS");
        $display("======================================");

        $display("Errors = %0d", errors);
        $display("FULL   = %b", full);
        $display("EMPTY  = %b", empty);

        if ((errors == 0) && empty && !full)
            $display("\nFINAL RESULT: ALL BOUNDARY TESTS PASSED");
        else
            $display("\nFINAL RESULT: BOUNDARY TEST FAILED");

        #20;
        $finish;
    end

    // Timeout protection
    initial begin
        #30000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
