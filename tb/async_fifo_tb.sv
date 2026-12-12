module async_fifo_tb;

    parameter DATA_WIDTH = 8;

    logic wr_clk, rd_clk;
    logic rst_n;

    logic wr_en, rd_en;
    logic [DATA_WIDTH-1:0] wr_data;
    logic [DATA_WIDTH-1:0] rd_data;

    logic full, empty;

    integer errors = 0;

    // FIFO DUT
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

    // Independent write clock: 10 ns period
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;

    // Independent read clock: 14 ns period
    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;

    // Write task
    task write_data(input logic [7:0] data);
        begin
            @(negedge wr_clk);
            wr_data = data;
            wr_en = 1;

            @(posedge wr_clk);
            #1;

            @(negedge wr_clk);
            wr_en = 0;
        end
    endtask

    // Read and verify task
    task read_and_check(input logic [7:0] expected);
        begin
            wait (empty == 0);

            @(negedge rd_clk);
            rd_en = 1;

            @(posedge rd_clk);
            #1;

            if (rd_data !== expected) begin
                $display("FAIL: Expected %h, received %h",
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

    initial begin
        $dumpfile("waveforms/async_fifo.vcd");
        $dumpvars(0, async_fifo_tb);

        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        // Apply reset
        #25;
        rst_n = 1;

        // Wait for both clock domains to complete reset release
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        #1;

        $display("Starting asynchronous FIFO test");

        // Write four values
        write_data(8'hA1);
        write_data(8'hB2);
        write_data(8'hC3);
        write_data(8'hD4);

        $display("Four values written successfully");

        // Allow pointer synchronization
        repeat (3) @(posedge rd_clk);

        // Read and verify four values
        read_and_check(8'hA1);
        read_and_check(8'hB2);
        read_and_check(8'hC3);
        read_and_check(8'hD4);

        // Check final empty status
        repeat (2) @(posedge rd_clk);
        #1;

        if (empty !== 1'b1) begin
            $display("FAIL: FIFO should be empty");
            errors = errors + 1;
        end
        else begin
            $display("PASS: FIFO empty flag asserted");
        end

        if (errors == 0)
            $display("FINAL RESULT: ALL TESTS PASSED");
        else
            $display("FINAL RESULT: %0d ERRORS", errors);

        $finish;
    end

endmodule
