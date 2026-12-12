module fifo_full_tb;

    logic [4:0] wr_ptr_gray_next;
    logic [4:0] rd_ptr_gray_sync;
    logic full;

    fifo_full #(
        .ADDR_WIDTH(4)
    ) dut (
        .wr_ptr_gray_next(wr_ptr_gray_next),
        .rd_ptr_gray_sync(rd_ptr_gray_sync),
        .full(full)
    );

    initial begin
        $dumpfile("waveforms/fifo_full.vcd");
        $dumpvars(0, fifo_full_tb);

        // Example: modified read pointer = 11000
        rd_ptr_gray_sync = 5'b00000;
        wr_ptr_gray_next = 5'b11000;
        #10;

        if (full !== 1'b1)
            $display("FAIL: Expected FULL");
        else
            $display("PASS: FIFO FULL detected");

        // Different pointer: FIFO is not full
        wr_ptr_gray_next = 5'b00001;
        #10;

        if (full !== 1'b0)
            $display("FAIL: Expected NOT FULL");
        else
            $display("PASS: FIFO NOT FULL detected");

        $display("FIFO full detection test completed.");
        $finish;
    end

endmodule
