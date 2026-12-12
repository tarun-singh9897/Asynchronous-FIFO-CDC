`timescale 1ns/1ps

module async_fifo_random_v2_tb;

    logic wr_clk = 0;
    logic rd_clk = 1;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    // Reference scoreboard
    logic [7:0] reference_mem [0:511];

    integer write_count = 0;
    integer read_count  = 0;
    integer errors      = 0;

    integer wr_i;
    integer rd_i;

    logic start_test = 0;
    logic wr_done = 0;
    logic rd_done = 0;

    logic [7:0] expected_data;

    // Independent deterministic LFSR seeds
    logic [15:0] wr_lfsr = 16'hACE1;
    logic [15:0] rd_lfsr = 16'hBEEF;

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

    // Clock periods: write = 10 ns, read = 14 ns.
    // Different rising-edge phases prevent coincident rising edges.
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // Write scoreboard monitor
    always @(posedge wr_clk) begin
        if (dut.wr_accept) begin
            reference_mem[write_count] = wr_data;
            write_count = write_count + 1;
        end
    end

    // Read scoreboard monitor
    always @(posedge rd_clk) begin
        if (dut.rd_accept) begin

            if (read_count >= write_count) begin
                $display("FAIL: Read accepted without a matching write");
                errors = errors + 1;
            end
            else begin
                expected_data = reference_mem[read_count];
            end

            read_count = read_count + 1;

            // Allow registered memory output to update
            #1;

            if (rd_data === expected_data) begin
                $display("PASS: Expected=%h Actual=%h",
                         expected_data, rd_data);
            end
            else begin
                $display("FAIL: Expected=%h Actual=%h",
                         expected_data, rd_data);
                errors = errors + 1;
            end
        end
    end

    // Deterministic randomized write traffic
    initial begin
        wait(start_test);

        for (wr_i = 0; wr_i < 300; wr_i = wr_i + 1) begin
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
    end

    // Deterministic randomized read traffic
    initial begin
        wait(start_test);

        for (rd_i = 0; rd_i < 300; rd_i = rd_i + 1) begin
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
    end

    // Main test sequence
    initial begin

        $dumpfile("waveforms/async_fifo_random_v2.vcd");
        $dumpvars(0, async_fifo_random_v2_tb);

        $display("======================================");
        $display("RANDOMIZED ASYNC FIFO VERIFICATION V2");
        $display("======================================");

        // Reset
        #40;
        rst_n = 1;

        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);

        #2;

        if (empty && !full)
            $display("PASS: FIFO initialized correctly");
        else begin
            $display("FAIL: FIFO initialization");
            errors = errors + 1;
        end

        // Random traffic
        $display("\nSTEP 1: Deterministic randomized traffic");

        start_test = 1;

        wait(wr_done && rd_done);

        // Stop random traffic and drain remaining data
        $display("\nSTEP 2: Drain remaining FIFO data");

        @(negedge rd_clk);
        rd_en = 1;

        repeat (250) @(posedge rd_clk);

        @(negedge rd_clk);
        rd_en = 0;

        // Allow CDC flags to settle
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);

        #2;

        // Final results
        $display("\n======================================");
        $display("RANDOMIZED V2 TEST RESULTS");
        $display("======================================");

        $display("Accepted writes = %0d", write_count);
        $display("Accepted reads  = %0d", read_count);
        $display("Errors          = %0d", errors);
        $display("FULL            = %b", full);
        $display("EMPTY           = %b", empty);

        if ((errors == 0) &&
            (write_count == read_count) &&
            empty && !full) begin

            $display("\nFINAL RESULT: ALL RANDOM V2 TESTS PASSED");
        end
        else begin
            $display("\nFINAL RESULT: RANDOM V2 TEST FAILED");
            errors = errors + 1;
        end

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
