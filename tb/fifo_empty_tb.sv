module fifo_empty_tb;

    logic [4:0] rd_ptr_gray_next;
    logic [4:0] wr_ptr_gray_sync;
    logic empty;

    fifo_empty #(
        .PTR_WIDTH(5)
    ) dut (
        .rd_ptr_gray_next(rd_ptr_gray_next),
        .wr_ptr_gray_sync(wr_ptr_gray_sync),
        .empty(empty)
    );

    initial begin
        $dumpfile("waveforms/fifo_empty.vcd");
        $dumpvars(0, fifo_empty_tb);

        // Equal pointers: FIFO is empty.
        rd_ptr_gray_next = 5'b00000;
        wr_ptr_gray_sync = 5'b00000;
        #10;

        if (empty !== 1'b1)
            $display("FAIL: Expected EMPTY");
        else
            $display("PASS: FIFO EMPTY detected");

        // Different pointers: FIFO is not empty.
        rd_ptr_gray_next = 5'b00001;
        #10;

        if (empty !== 1'b0)
            $display("FAIL: Expected NOT EMPTY");
        else
            $display("PASS: FIFO NOT EMPTY detected");

        $display("FIFO empty detection test completed.");
        $finish;
    end

endmodule
