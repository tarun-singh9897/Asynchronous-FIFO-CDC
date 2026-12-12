`timescale 1ns/1ps

module async_fifo_random_tb;

    logic wr_clk = 0;
    logic rd_clk = 0;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    // Reference scoreboard memory
    logic [7:0] reference_mem [0:15];

    integer model_wr_ptr = 0;
    integer model_rd_ptr = 0;

    integer write_count = 0;
    integer read_count = 0;
    integer errors = 0;

    integer i;

    logic start_test = 0;
    logic wr_done = 0;
    logic rd_done = 0;

    logic [7:0] expected_data;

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

    // Reference model: accepted writes
    always @(posedge wr_clk) begin
        if (dut.wr_accept) begin
            reference_mem[model_wr_ptr] = wr_data;
            model_wr_ptr = (model_wr_ptr + 1) % 16;
            write_count = write_count + 1;
        end
    end

    // Reference model: accepted reads
    always @(posedge rd_clk) begin
        if (dut.rd_accept) begin

            expected_data = reference_mem[model_rd_ptr];

            model_rd_ptr = (model_rd_ptr + 1) % 16;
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

    // Random write traffic
    initial begin
        wait(start_test);

        for (i = 0; i < 300; i = i + 1) begin
            @(negedge wr_clk);

            wr_en = $urandom_range(0, 1);
            wr_data = $urandom_range(0, 255);
        end

        @(negedge wr_clk);
        wr_en = 0;
        wr_done = 1;
    end

    // Random read traffic
    initial begin
        wait(start_test);

        for (i = 0; i < 300; i = i + 1) begin
            @(negedge rd_clk);

            rd_en = $urandom_range(0, 1);
        end

        @(negedge rd_clk);
        rd_en = 0;
        rd_done = 1;
    end

    // Main test sequence
    initial begin

        $dumpfile("waveforms/async_fifo_random.vcd");
        $dumpvars(0, async_fifo_random_tb);

        $display("====================================");
        $display("RANDOMIZED ASYNC FIFO VERIFICATION");
        $display("====================================");

        // Initial reset
        #40;
        rst_n = 1;

        repeat (5) @(posedge wr_clk);
        repeat (5) @(posedge rd_clk);

        #1;

        if (empty && !full)
            $display("PASS: FIFO initialized correctly");
        else begin
            $display("FAIL: FIFO initialization");
            errors = errors + 1;
        end

        // Start random traffic
        $display("\nSTEP 1: Random write/read operations");

        start_test = 1;

        wait(wr_done && rd_done);

        // Drain remaining FIFO entries
        $display("\nSTEP 2: Drain remaining FIFO data");

        @(negedge rd_clk);
        rd_en = 1;

        repeat (40) @(posedge rd_clk);

        @(negedge rd_clk);
        rd_en = 0;

        // Allow synchronization and flag updates
        repeat (5) @(posedge rd_clk);
        repeat (5) @(posedge wr_clk);

        #2;

        // Final checks
        $display("\n====================================");
        $display("RANDOMIZED TEST RESULTS");
        $display("====================================");

        $display("Accepted writes = %0d", write_count);
        $display("Accepted reads  = %0d", read_count);
        $display("Errors          = %0d", errors);
        $display("FULL            = %b", full);
        $display("EMPTY           = %b", empty);

        if ((errors == 0) &&
            (write_count == read_count) &&
            empty && !full) begin

            $display("\nFINAL RESULT: ALL RANDOM TESTS PASSED");

        end
        else begin
            $display("\nFINAL RESULT: RANDOM TEST FAILED");
            errors = errors + 1;
        end

        #20;
        $finish;
    end

    // Timeout protection
    initial begin
        #20000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule
