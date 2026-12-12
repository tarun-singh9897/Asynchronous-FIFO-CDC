module async_fifo_full_tb;

    logic wr_clk, rd_clk;
    logic rst_n;
    logic wr_en, rd_en;
    logic [7:0] wr_data;
    logic [7:0] rd_data;
    logic full, empty;

    logic [4:0] saved_wr_ptr;
    integer i;
    integer errors = 0;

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

    // Write clock: 10 ns period
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;

    // Read clock: 14 ns period
    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;

    // Write one value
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

    initial begin
        $dumpfile("waveforms/async_fifo_full.vcd");
        $dumpvars(0, async_fifo_full_tb);

        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        #25;
        rst_n = 1;

        // Wait for reset release in both clock domains
        repeat (3) @(posedge wr_clk);
        repeat (3) @(posedge rd_clk);
        #1;

        // Fill all 16 locations
        for (i = 0; i < 16; i = i + 1)
            write_data(i);

        #1;

        if (full !== 1'b1) begin
            $display("FAIL: FULL flag not asserted");
            errors = errors + 1;
        end
        else begin
            $display("PASS: FIFO FULL after 16 writes");
        end

        // Try one extra write while full
        saved_wr_ptr = dut.wr_ptr_bin;

        @(negedge wr_clk);
        wr_data = 8'hFF;
        wr_en = 1;

        @(posedge wr_clk);
        #1;

        if (dut.wr_ptr_bin !== saved_wr_ptr) begin
            $display("FAIL: Write pointer advanced while FULL");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Extra write rejected while FULL");
        end

        @(negedge wr_clk);
        wr_en = 0;

        // Read one entry to free one location
        wait (empty == 0);

        @(negedge rd_clk);
        rd_en = 1;

        @(posedge rd_clk);
        #1;

        if (rd_data !== 8'h00) begin
            $display("FAIL: First read expected 00, got %h", rd_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: First entry read correctly");
        end

        @(negedge rd_clk);
        rd_en = 0;

        // Allow read pointer to cross into write domain
        repeat (4) @(posedge wr_clk);
        #1;

        if (full !== 1'b0) begin
            $display("FAIL: FULL did not clear after read");
            errors = errors + 1;
        end
        else begin
            $display("PASS: FULL cleared after one read");
        end

        if (errors == 0)
            $display("FINAL RESULT: ALL FULL TESTS PASSED");
        else
            $display("FINAL RESULT: %0d ERRORS", errors);

        $finish;
    end

endmodule
