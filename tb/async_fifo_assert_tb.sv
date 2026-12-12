`timescale 1ns/1ps

module async_fifo_assert_tb;

    logic wr_clk = 0;
    logic rd_clk = 1;

    // Start HIGH so we can generate a real falling reset edge
    logic rst_n = 1;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    integer errors = 0;
    integer checks = 0;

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

    // -----------------------------------------
    // WRITE POINTER TRANSITION ASSERTION
    // -----------------------------------------

    logic [4:0] wr_ptr_before;
    logic wr_accept_before;

    always @(posedge wr_clk) begin
        if (rst_n && dut.wr_rst_n) begin

            wr_ptr_before = dut.wr_ptr_bin;
            wr_accept_before = dut.wr_accept;

            #1;

            if (wr_accept_before) begin

                assert (dut.wr_ptr_bin == wr_ptr_before + 1'b1)
                else begin
                    $error("ASSERTION FAILED: Write pointer did not increment");
                    errors = errors + 1;
                end

            end
            else begin

                assert (dut.wr_ptr_bin == wr_ptr_before)
                else begin
                    $error("ASSERTION FAILED: Write pointer changed without acceptance");
                    errors = errors + 1;
                end

            end

            checks = checks + 1;
        end
    end

    // -----------------------------------------
    // READ POINTER TRANSITION ASSERTION
    // -----------------------------------------

    logic [4:0] rd_ptr_before;
    logic rd_accept_before;

    always @(posedge rd_clk) begin
        if (rst_n && dut.rd_rst_n) begin

            rd_ptr_before = dut.rd_ptr_bin;
            rd_accept_before = dut.rd_accept;

            #1;

            if (rd_accept_before) begin

                assert (dut.rd_ptr_bin == rd_ptr_before + 1'b1)
                else begin
                    $error("ASSERTION FAILED: Read pointer did not increment");
                    errors = errors + 1;
                end

            end
            else begin

                assert (dut.rd_ptr_bin == rd_ptr_before)
                else begin
                    $error("ASSERTION FAILED: Read pointer changed without acceptance");
                    errors = errors + 1;
                end

            end

            checks = checks + 1;
        end
    end

    // -----------------------------------------
    // MAIN TEST
    // -----------------------------------------

    initial begin

        $dumpfile("waveforms/async_fifo_assert.vcd");
        $dumpvars(0, async_fifo_assert_tb);

        $display("====================================");
        $display("ASYNC FIFO ASSERTION VERIFICATION");
        $display("====================================");

        // Generate an actual asynchronous reset edge
        #1 rst_n = 0;

        // INITIAL RESET ASSERTIONS
        #1;

        assert (dut.wr_ptr_bin == 0)
        else begin
            $error("ASSERTION FAILED: Write pointer not zero during reset");
            errors = errors + 1;
        end
        checks = checks + 1;

        assert (dut.rd_ptr_bin == 0)
        else begin
            $error("ASSERTION FAILED: Read pointer not zero during reset");
            errors = errors + 1;
        end
        checks = checks + 1;

        assert (full == 0)
        else begin
            $error("ASSERTION FAILED: FULL not cleared during reset");
            errors = errors + 1;
        end
        checks = checks + 1;

        assert (empty == 1)
        else begin
            $error("ASSERTION FAILED: EMPTY not asserted during reset");
            errors = errors + 1;
        end
        checks = checks + 1;

        $display("PASS: Initial reset assertions");

        // Keep reset active and allow synchronization
        repeat (5) @(posedge wr_clk);
        #1 rst_n = 1;

        // Wait for independent reset release
        repeat (4) @(posedge wr_clk);
        repeat (4) @(posedge rd_clk);

        // -----------------------------------------
        // TEST 1: READ WHILE EMPTY
        // -----------------------------------------

        $display("\nTEST 1: Read request while EMPTY");

        @(negedge rd_clk);
        rd_en = 1;

        repeat (3) @(negedge rd_clk);

        rd_en = 0;

        // -----------------------------------------
        // TEST 2: WRITE 16 ENTRIES
        // -----------------------------------------

        $display("\nTEST 2: Fill FIFO");

        repeat (16) begin
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = wr_data + 1;
        end

        @(negedge wr_clk);
        wr_en = 0;

        wait(full == 1);

        $display("PASS: FIFO reached FULL");

        // -----------------------------------------
        // TEST 3: WRITE WHILE FULL
        // -----------------------------------------

        $display("\nTEST 3: Write request while FULL");

        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;

        repeat (3) @(negedge wr_clk);

        wr_en = 0;

        // -----------------------------------------
        // TEST 4: READ ALL ENTRIES
        // -----------------------------------------

        $display("\nTEST 4: Read FIFO entries");

        wait(empty == 0);

        repeat (16) begin
            @(negedge rd_clk);
            rd_en = 1;
        end

        @(negedge rd_clk);
        rd_en = 0;

        wait(empty == 1);

        repeat (3) @(posedge wr_clk);

        // -----------------------------------------
        // FINAL RESULTS
        // -----------------------------------------

        $display("\n====================================");
        $display("ASSERTION TEST RESULTS");
        $display("====================================");

        $display("Assertion checks = %0d", checks);
        $display("Assertion errors = %0d", errors);

        if (errors == 0)
            $display("FINAL RESULT: ALL ASSERTION CHECKS PASSED");
        else
            $display("FINAL RESULT: ASSERTION TEST FAILED");

        $display("====================================");

        $finish;

    end

endmodule
