`timescale 1ns/1ps

module async_fifo_coverage_tb;

    logic wr_clk = 0;
    logic rd_clk = 1;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    logic [7:0] reference_mem [0:511];

    integer write_count = 0;
    integer read_count = 0;
    integer errors = 0;

    integer cov_write = 0;
    integer cov_read = 0;
    integer cov_full = 0;
    integer cov_empty = 0;
    integer cov_simultaneous = 0;
    integer cov_full_recovery = 0;
    integer cov_write_blocked = 0;
    integer cov_read_blocked = 0;

    integer i;
    logic start_test = 0;
    logic wr_done = 0;
    logic rd_done = 0;

    logic [7:0] expected_data;

    logic [15:0] wr_lfsr = 16'hACE1;
    logic [15:0] rd_lfsr = 16'hBEEF;

    logic previous_full = 0;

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

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // Write-domain monitor and coverage
    always @(posedge wr_clk) begin
        if (rst_n) begin

            if (full)
                cov_full = cov_full + 1;

            if (wr_en && full)
                cov_write_blocked = cov_write_blocked + 1;

            if (dut.wr_accept) begin
                reference_mem[write_count] = wr_data;
                write_count = write_count + 1;
                cov_write = cov_write + 1;
            end

            if (full && !previous_full)
                previous_full = 1;

            if (!full && previous_full) begin
                cov_full_recovery = cov_full_recovery + 1;
                previous_full = 0;
            end
        end
        else begin
            previous_full = 0;
        end
    end

    // Read-domain monitor and coverage
    always @(posedge rd_clk) begin
        if (rst_n) begin

            if (empty)
                cov_empty = cov_empty + 1;

            if (rd_en && empty)
                cov_read_blocked = cov_read_blocked + 1;

            if (dut.rd_accept) begin

                if (read_count >= write_count) begin
                    $display("FAIL: Read without matching write");
                    errors = errors + 1;
                    expected_data = 8'hxx;
                end
                else begin
                    expected_data = reference_mem[read_count];
                end

                read_count = read_count + 1;
                cov_read = cov_read + 1;

                #1;

                if (rd_data !== expected_data) begin
                    $display("FAIL: Expected=%h Actual=%h",
                             expected_data, rd_data);
                    errors = errors + 1;
                end
            end
        end
    end

    // Observe simultaneous requests.
    // This counts overlapping requests, not necessarily two accepted operations.
    always @(posedge wr_clk) begin
        if (rst_n && wr_en && rd_en)
            cov_simultaneous = cov_simultaneous + 1;
    end

    // Randomized write traffic
    initial begin
        wait(start_test);

        for (i = 0; i < 300; i = i + 1) begin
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

    // Randomized read traffic
    initial begin
        wait(start_test);

        for (i = 0; i < 300; i = i + 1) begin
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

    initial begin
        $dumpfile("waveforms/async_fifo_coverage.vcd");
        $dumpvars(0, async_fifo_coverage_tb);

        $display("======================================");
        $display("ASYNC FIFO FUNCTIONAL COVERAGE TEST");
        $display("======================================");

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

        $display("\nSTEP 1: Randomized traffic");
        start_test = 1;

        wait(wr_done && rd_done);

        $display("\nSTEP 2: Drain remaining data");

        @(negedge rd_clk);
        rd_en = 1;

        repeat (250) @(posedge rd_clk);

        @(negedge rd_clk);
        rd_en = 0;

        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);

        #2;

        $display("\n======================================");
        $display("FUNCTIONAL COVERAGE REPORT");
        $display("======================================");

        $display("Accepted writes             = %0d", cov_write);
        $display("Accepted reads              = %0d", cov_read);
        $display("FULL observations           = %0d", cov_full);
        $display("EMPTY observations          = %0d", cov_empty);
        $display("Simultaneous requests       = %0d", cov_simultaneous);
        $display("FULL recovery events        = %0d", cov_full_recovery);
        $display("Writes blocked by FULL      = %0d", cov_write_blocked);
        $display("Reads blocked by EMPTY      = %0d", cov_read_blocked);

        $display("\n======================================");
        $display("FINAL VERIFICATION RESULTS");
        $display("======================================");

        $display("Total writes = %0d", write_count);
        $display("Total reads  = %0d", read_count);
        $display("Errors       = %0d", errors);
        $display("FULL         = %b", full);
        $display("EMPTY        = %b", empty);

        if ((errors == 0) &&
            (write_count == read_count) &&
            empty && !full) begin
            $display("\nFINAL RESULT: FUNCTIONAL COVERAGE TEST PASSED");
        end
        else begin
            $display("\nFINAL RESULT: FUNCTIONAL COVERAGE TEST FAILED");
        end

        #20;
        $finish;
    end

    initial begin
        #30000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
