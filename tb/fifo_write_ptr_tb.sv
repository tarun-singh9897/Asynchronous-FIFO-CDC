module fifo_write_ptr_tb;

    logic wr_clk;
    logic rst_n;
    logic wr_en;
    logic [4:0] wr_ptr;

    fifo_write_ptr #(
        .ADDR_WIDTH(4)
    ) dut (
        .wr_clk(wr_clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_ptr(wr_ptr)
    );

    // Generate write clock
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;

    initial begin
        $dumpfile("waveforms/fifo_write_ptr.vcd");
        $dumpvars(0, fifo_write_ptr_tb);

        rst_n = 0;
        wr_en = 0;

        // Reset
        #12;
        rst_n = 1;

        // Test pointer increment
        wr_en = 1;
        repeat (3) begin
            @(posedge wr_clk);
            #1;
        end

        if (wr_ptr !== 5'd3)
            $display("FAIL: Expected 3, got %0d", wr_ptr);
        else
            $display("PASS: Pointer incremented to 3");

        // Test pointer hold
        wr_en = 0;
        repeat (2) @(posedge wr_clk);
        #1;

        if (wr_ptr !== 5'd3)
            $display("FAIL: Pointer should hold at 3");
        else
            $display("PASS: Pointer held at 3");

        // Test further increment
        wr_en = 1;
        repeat (2) begin
            @(posedge wr_clk);
            #1;
        end

        if (wr_ptr !== 5'd5)
            $display("FAIL: Expected 5, got %0d", wr_ptr);
        else
            $display("PASS: Pointer incremented to 5");

        $display("Write pointer test completed.");
        $finish;
    end

endmodule
