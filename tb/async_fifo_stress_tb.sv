`timescale 1ns/1ps

module async_fifo_stress_tb;

    localparam DATA_WIDTH = 8;
    localparam ADDR_WIDTH = 4;

    logic wr_clk = 0;
    logic rd_clk = 0;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [7:0] wr_data = 0;
    logic [7:0] rd_data;

    logic full;
    logic empty;

    logic [7:0] expected_queue[$];

    integer write_count = 0;
    integer read_count = 0;
    integer write_index;
    integer read_index;
    integer delay_cycles;
    integer seed = 12345;

    logic [31:0] random_value;
    logic [7:0] expected_data;

    // Functional coverage counters
    integer full_hits = 0;
    integer empty_hits = 0;
    integer partial_hits = 0;
    integer simultaneous_hits = 0;
    integer wr_wrap_hits = 0;
    integer rd_wrap_hits = 0;

    logic [4:0] previous_wr_ptr = 0;
    logic [4:0] previous_rd_ptr = 0;
    logic [4:0] observed_occupancy;

    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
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

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    // Observe write-domain coverage
    always @(posedge wr_clk) begin
        #1;
        if (!rst_n) begin
            previous_wr_ptr = 0;
        end
        else begin
            if (full)
                full_hits = full_hits + 1;

            if (previous_wr_ptr == 5'b11111 &&
                dut.wr_ptr_bin == 5'b00000)
                wr_wrap_hits = wr_wrap_hits + 1;

            previous_wr_ptr = dut.wr_ptr_bin;
        end
    end

    // Observe read-domain coverage
    always @(posedge rd_clk) begin
        #1;
        if (!rst_n) begin
            previous_rd_ptr = 0;
        end
        else begin
            if (empty)
                empty_hits = empty_hits + 1;

            if (previous_rd_ptr == 5'b11111 &&
                dut.rd_ptr_bin == 5'b00000)
                rd_wrap_hits = rd_wrap_hits + 1;

            previous_rd_ptr = dut.rd_ptr_bin;
        end
    end

    // Observe FIFO occupancy and overlapping enables
    always begin
        #1;
        if (rst_n) begin
            observed_occupancy =
                dut.wr_ptr_bin - dut.rd_ptr_bin;

            if (observed_occupancy > 0 &&
                observed_occupancy < 16)
                partial_hits = partial_hits + 1;

            if (wr_en && rd_en && !full && !empty)
                simultaneous_hits = simultaneous_hits + 1;
        end
    end

    task automatic write_item(input logic [7:0] data);
        begin
            wait(full == 0);
            @(negedge wr_clk);
            wr_data = data;
            wr_en = 1;

            @(posedge wr_clk);
            expected_queue.push_back(data);
            write_count++;

            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    task automatic read_item;
        begin
            wait(empty == 0);
            @(negedge rd_clk);
            rd_en = 1;

            @(posedge rd_clk);
            #1;

            if (expected_queue.size() == 0) begin
                $display("FAIL: Scoreboard empty during read");
                $fatal(1);
            end

            expected_data = expected_queue.pop_front();

            if (rd_data !== expected_data) begin
                $display("FAIL: Expected=%h Actual=%h",
                         expected_data, rd_data);
                $fatal(1);
            end

            read_count++;

            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask

    initial begin
        $dumpfile("waveforms/async_fifo_stress.vcd");
        $dumpvars(0, async_fifo_stress_tb);

        $display("Starting FIFO randomized stress test");

        // Reset
        #20;
        rst_n = 1;

        // Wait for reset release in both clock domains
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        #1;

        // Concurrent randomized writes and reads
        fork
            begin
                for (write_index = 0;
                     write_index < 200;
                     write_index = write_index + 1) begin

                    random_value = $random(seed);
                    write_item(random_value[7:0]);

                    delay_cycles = $unsigned(random_value) % 4;
                    repeat(delay_cycles) @(negedge wr_clk);
                end
            end

            begin
                for (read_index = 0;
                     read_index < 200;
                     read_index = read_index + 1) begin

                    random_value = $random(seed);
                    read_item();

                    delay_cycles = $unsigned(random_value) % 4;
                    repeat(delay_cycles) @(negedge rd_clk);
                end
            end
        join

        // Allow final pointer synchronization
        repeat(5) @(posedge rd_clk);
        #1;

        if (expected_queue.size() != 0) begin
            $display("FAIL: Scoreboard contains %0d entries",
                     expected_queue.size());
            $fatal(1);
        end

        if (empty !== 1'b1) begin
            $display("FAIL: FIFO did not become empty");
            $fatal(1);
        end

        $display("--------------------------------");
        $display("Total writes = %0d", write_count);
        $display("Total reads  = %0d", read_count);
        $display("Scoreboard remaining = %0d",
                 expected_queue.size());

        $display("===== FUNCTIONAL COVERAGE =====");
        $display("FULL observations        = %0d", full_hits);
        $display("EMPTY observations       = %0d", empty_hits);
        $display("Partial occupancy samples= %0d", partial_hits);
        $display("Overlapping read/write   = %0d", simultaneous_hits);
        $display("Write pointer wraps      = %0d", wr_wrap_hits);
        $display("Read pointer wraps       = %0d", rd_wrap_hits);

        $display("FINAL RESULT: STRESS TEST PASSED");
        $display("--------------------------------");

        $finish;
    end

    initial begin
        #100000;
        $display("FAIL: Simulation timeout");
        $fatal(1);
    end

endmodule
