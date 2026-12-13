`timescale 1ns/1ps

module async_fifo_random_multiseed_tb;

    logic wr_clk = 0;
    logic rd_clk = 1;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    logic [7:0] reference_mem [0:4095];

    integer write_count = 0;
    integer read_count = 0;
    integer errors = 0;

    integer wr_i;
    integer rd_i;
    integer seed_number;
    integer run_errors;
    integer run_writes;
    integer run_reads;

    logic [15:0] wr_lfsr;
    logic [15:0] rd_lfsr;

    logic [7:0] expected_data;
    logic expected_valid = 0;

    logic start_test = 0;
    logic wr_done = 0;
    logic rd_done = 0;

    logic [15:0] wr_seed;
    logic [15:0] rd_seed;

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

    // Independent asynchronous clocks
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // =========================================
    // WRITE SCOREBOARD MONITOR
    // =========================================

    always @(posedge wr_clk) begin
        if (rst_n && dut.wr_rst_n && dut.wr_accept) begin

            if (write_count >= 4096) begin
                $display("FAIL: Scoreboard write limit exceeded");
                errors = errors + 1;
            end
            else begin
                reference_mem[write_count] = wr_data;
                write_count = write_count + 1;
            end
        end
    end

    // =========================================
    // READ SCOREBOARD MONITOR
    // =========================================

    always @(posedge rd_clk) begin
        if (rst_n && dut.rd_rst_n && dut.rd_accept) begin

            expected_valid = 0;

            if (read_count >= write_count) begin
                $display("FAIL: Read accepted without matching write");
                errors = errors + 1;
            end
            else begin
                expected_data = reference_mem[read_count];
                expected_valid = 1;
            end

            read_count = read_count + 1;

            // Wait for registered memory output
            #1;

            if (expected_valid) begin
                if (rd_data !== expected_data) begin
                    $display(
                        "FAIL: Expected=%h Actual=%h",
                        expected_data, rd_data
                    );
                    errors = errors + 1;
                end
            end
        end
    end

    // =========================================
    // WRITE RANDOM TRAFFIC
    // =========================================

    initial begin
        forever begin
            wait(start_test);

            wr_done = 0;

            for (wr_i = 0; wr_i < 500; wr_i = wr_i + 1) begin
                @(negedge wr_clk);

                wr_lfsr = {
                    wr_lfsr[14:0],
                    wr_lfsr[15] ^ wr_lfsr[13] ^
                    wr_lfsr[12] ^ wr_lfsr[10]
                };

                wr_en = wr_lfsr[0];
                wr_data = wr_lfsr[15:8];
            end

            @(negedge wr_clk);
            wr_en = 0;
            wr_done = 1;

            wait(!start_test);
        end
    end

    // =========================================
    // READ RANDOM TRAFFIC
    // =========================================

    initial begin
        forever begin
            wait(start_test);

            rd_done = 0;

            for (rd_i = 0; rd_i < 500; rd_i = rd_i + 1) begin
                @(negedge rd_clk);

                rd_lfsr = {
                    rd_lfsr[14:0],
                    rd_lfsr[15] ^ rd_lfsr[13] ^
                    rd_lfsr[12] ^ rd_lfsr[10]
                };

                rd_en = rd_lfsr[0];
            end

            @(negedge rd_clk);
            rd_en = 0;
            rd_done = 1;

            wait(!start_test);
        end
    end

    // =========================================
    // MAIN TEST
    // =========================================

    initial begin

        $dumpfile("waveforms/async_fifo_random_multiseed.vcd");
        $dumpvars(0, async_fifo_random_multiseed_tb);

        $display("==========================================");
        $display("MULTI-SEED RANDOMIZED FIFO VERIFICATION");
        $display("==========================================");

        // Three independent deterministic seed combinations
        for (seed_number = 1; seed_number <= 3;
             seed_number = seed_number + 1) begin

            if (seed_number == 1) begin
                wr_seed = 16'hACE1;
                rd_seed = 16'hBEEF;
            end
            else if (seed_number == 2) begin
                wr_seed = 16'h1234;
                rd_seed = 16'h5678;
            end
            else begin
                wr_seed = 16'hA5A5;
                rd_seed = 16'h5A5A;
            end

            $display("\n==========================================");
            $display("STARTING SEED RUN %0d", seed_number);
            $display("Write seed = %h", wr_seed);
            $display("Read seed  = %h", rd_seed);
            $display("==========================================");

            // Reset and clear scoreboard
            start_test = 0;
            wr_en = 0;
            rd_en = 0;
            rst_n = 0;

            write_count = 0;
            read_count = 0;
            run_errors = errors;

            wr_done = 0;
            rd_done = 0;

            wr_lfsr = wr_seed;
            rd_lfsr = rd_seed;

            repeat (5) @(negedge wr_clk);
            rst_n = 1;

            // Allow both reset synchronizers to release
            repeat (5) @(posedge wr_clk);
            repeat (5) @(posedge rd_clk);

            #2;

            if (!empty || full) begin
                $display("FAIL: FIFO reset state incorrect");
                errors = errors + 1;
            end

            // Start randomized traffic
            start_test = 1;

            wait(wr_done && rd_done);

            // Stop random traffic
            start_test = 0;

            @(negedge wr_clk);
            wr_en = 0;

            @(negedge rd_clk);
            rd_en = 0;

            // Drain remaining FIFO entries
            $display("Draining remaining FIFO entries...");

            @(negedge rd_clk);
            rd_en = 1;

            // Drain using a bounded number of read-clock cycles.
            // Reads are automatically rejected once EMPTY is asserted.
            repeat (300) @(posedge rd_clk);

            @(negedge rd_clk);
            rd_en = 0;

            // Allow final synchronized flags to settle
            repeat (5) @(posedge rd_clk);
            repeat (5) @(posedge wr_clk);

            #2;

            run_writes = write_count;
            run_reads = read_count;
            run_errors = errors - run_errors;

            $display("\nSEED RUN %0d RESULTS", seed_number);
            $display("Accepted writes = %0d", run_writes);
            $display("Accepted reads  = %0d", run_reads);
            $display("Errors          = %0d", run_errors);
            $display("FULL            = %b", full);
            $display("EMPTY           = %b", empty);

            if ((run_errors == 0) &&
                (run_writes == run_reads) &&
                empty && !full) begin

                $display("SEED RUN %0d: PASS", seed_number);
            end
            else begin
                $display("SEED RUN %0d: FAIL", seed_number);
                errors = errors + 1;
            end

            // Allow generator processes to finish waiting
            #20;
        end

        // =====================================
        // FINAL RESULTS
        // =====================================

        $display("\n==========================================");
        $display("MULTI-SEED FINAL RESULTS");
        $display("==========================================");

        $display("Total assertion/scoreboard errors = %0d", errors);

        if (errors == 0)
            $display("FINAL RESULT: ALL MULTI-SEED TESTS PASSED");
        else
            $display("FINAL RESULT: MULTI-SEED TEST FAILED");

        $display("==========================================");

        $finish;
    end

    // Timeout protection
    initial begin
        #100000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
