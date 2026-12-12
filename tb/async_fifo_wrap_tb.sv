module async_fifo_wrap_tb;

    logic wr_clk, rd_clk;
    logic rst_n;
    logic wr_en, rd_en;
    logic [7:0] wr_data;
    logic [7:0] rd_data;
    logic full, empty;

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

    // Independent clocks
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;

    // Write task
    task write_data(input logic [7:0] data);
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

    // Read and verify task
    task read_check(input logic [7:0] expected);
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

            @(negedge rd_clk);
            rd_en = 0;
        end
    endtask

    initial begin
        $dumpfile("waveforms/async_fifo_wrap.vcd");
        $dumpvars(0, async_fifo_wrap_tb);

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

        // First complete FIFO cycle
        $display("Starting first FIFO cycle");

        for (i = 0; i < 16; i = i + 1)
            write_data(i);

        repeat (4) @(posedge rd_clk);

        for (i = 0; i < 16; i = i + 1)
            read_check(i);

        repeat (4) @(posedge wr_clk);
        repeat (2) @(posedge rd_clk);

        // Second complete FIFO cycle
        $display("Starting second FIFO cycle");

        for (i = 0; i < 16; i = i + 1)
            write_data(8'h80 + i);

        repeat (4) @(posedge rd_clk);

        for (i = 0; i < 16; i = i + 1)
            read_check(8'h80 + i);

        repeat (3) @(posedge rd_clk);
        #1;

        // Check final pointer positions
        if (dut.wr_ptr_bin !== 5'd0) begin
            $display("FAIL: Write pointer did not wrap to zero");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Write pointer wrapped to zero");
        end

        if (dut.rd_ptr_bin !== 5'd0) begin
            $display("FAIL: Read pointer did not wrap to zero");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Read pointer wrapped to zero");
        end

        if (empty !== 1'b1) begin
            $display("FAIL: FIFO should be empty");
            errors = errors + 1;
        end
        else begin
            $display("PASS: FIFO empty after wraparound");
        end

        if (errors == 0)
            $display("FINAL RESULT: ALL WRAPAROUND TESTS PASSED");
        else
            $display("FINAL RESULT: %0d ERRORS", errors);

        $finish;
    end

endmodule
