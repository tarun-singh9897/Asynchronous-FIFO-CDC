module bin_to_gray_tb;

    logic [4:0] bin_ptr;
    logic [4:0] gray_ptr;

    bin_to_gray #(
        .PTR_WIDTH(5)
    ) dut (
        .bin_ptr(bin_ptr),
        .gray_ptr(gray_ptr)
    );

    initial begin
        $dumpfile("waveforms/bin_to_gray.vcd");
        $dumpvars(0, bin_to_gray_tb);

        bin_ptr = 5'd0;
        #10;
        if (gray_ptr !== 5'b00000)
            $display("FAIL: Binary 0");
        else
            $display("PASS: Binary 0 -> Gray 00000");

        bin_ptr = 5'd1;
        #10;
        if (gray_ptr !== 5'b00001)
            $display("FAIL: Binary 1");
        else
            $display("PASS: Binary 1 -> Gray 00001");

        bin_ptr = 5'd2;
        #10;
        if (gray_ptr !== 5'b00011)
            $display("FAIL: Binary 2");
        else
            $display("PASS: Binary 2 -> Gray 00011");

        bin_ptr = 5'd3;
        #10;
        if (gray_ptr !== 5'b00010)
            $display("FAIL: Binary 3");
        else
            $display("PASS: Binary 3 -> Gray 00010");

        bin_ptr = 5'd4;
        #10;
        if (gray_ptr !== 5'b00110)
            $display("FAIL: Binary 4");
        else
            $display("PASS: Binary 4 -> Gray 00110");

        $display("Binary-to-Gray test completed.");
        $finish;
    end

endmodule
