module fifo_read_ptr_tb;

    logic rd_clk;
    logic rst_n;
    logic rd_en;
    logic [4:0] rd_ptr;

    fifo_read_ptr #(
        .ADDR_WIDTH(4)
    ) dut (
        .rd_clk(rd_clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_ptr(rd_ptr)
    );

    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;

    initial begin
        $dumpfile("waveforms/fifo_read_ptr.vcd");
        $dumpvars(0, fifo_read_ptr_tb);

        rst_n = 0;
        rd_en = 0;

        #15;
        rst_n = 1;

        rd_en = 1;

        repeat (3) begin
            @(posedge rd_clk);
            #1;
        end

        if (rd_ptr !== 5'd3)
            $display("FAIL: Expected 3, got %0d", rd_ptr);
        else
            $display("PASS: Read pointer incremented to 3");

        rd_en = 0;

        repeat (2) @(posedge rd_clk);
        #1;

        if (rd_ptr !== 5'd3)
            $display("FAIL: Read pointer should hold at 3");
        else
            $display("PASS: Read pointer held at 3");

        $display("Read pointer test completed.");
        $finish;
    end

endmodule
