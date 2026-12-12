`timescale 1ns/1ps

module async_fifo_simultaneous_tb;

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

    // FIFO DUT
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

    // Write one data item
    task automatic write_one(input logic [7:0] data);
        begin
            wait (full == 0);

            @(negedge wr_clk);
            wr_data = data;
            wr_en = 1;

            @(posedge wr_clk);
            #1;

            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    // Read one data item and compare it with expected data
    task automatic read_check(input logic [7:0] expected);
        begin
            wait (empty == 0);

            @(negedge rd_clk);
            rd_en = 1;

            @(posedge rd_clk);
            #1;

            if (rd_data !== expected) begin
                $display("FAIL: Expected=%h Actual=%h",
                         expected, rd_data);
                errors = errors + 1;
            end
            else begin
                $display("PASS: Read data = %h", rd_data);
            end

            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask

    // Main test
    initial begin

        $dumpfile("waveforms/async_fifo_simultaneous.vcd");
        $dumpvars(0, async_fifo_simultaneous_tb);

        $display("====================================");
        $display("SIMULTANEOUS READ/WRITE FIFO TEST");
        $display("====================================");

        // Reset
        #30;
        rst_n = 1;

        // Wait for reset release in both clock domains
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        #1;

        // Step 1: Initially write four entries
        $display("\nSTEP 1: Writing initial data");

        write_one(8'h10);
        write_one(8'h20);
        write_one(8'h30);
        write_one(8'h40);

        repeat (4) @(posedge rd_clk);

        // Step 2: Read old entries while writing new entries
        $display("\nSTEP 2: Simultaneous read and write");

        fork
            begin
                write_one(8'h50);
                write_one(8'h60);
                write_one(8'h70);
                write_one(8'h80);
            end

            begin
                read_check(8'h10);
                read_check(8'h20);
                read_check(8'h30);
                read_check(8'h40);
            end
        join

        // Step 3: Read newly written entries
        $display("\nSTEP 3: Reading newly written data");

        read_check(8'h50);
        read_check(8'h60);
        read_check(8'h70);
        read_check(8'h80);

        // Allow final status synchronization
        repeat (5) @(posedge rd_clk);
        #2;

        // Step 4: Final verification
        $display("\nSTEP 4: Final FIFO status");

        $display("FULL  = %b", full);
        $display("EMPTY = %b", empty);
        $display("ERRORS = %0d", errors);

        if ((errors == 0) && (empty == 1) && (full == 0)) begin
            $display("\nFINAL RESULT: ALL TESTS PASSED");
        end
        else begin
            $display("\nFINAL RESULT: TEST FAILED");
        end

        #20;
        $finish;
    end

    // Simulation timeout protection
    initial begin
        #10000;
        $display("ERROR: Simulation timeout");
        $finish;
    end

endmodule

