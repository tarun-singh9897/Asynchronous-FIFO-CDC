module sync_2ff_tb;

    logic clk;
    logic rst_n;
    logic [4:0] async_in;
    logic [4:0] sync_out;

    sync_2ff #(
        .WIDTH(5)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .async_in(async_in),
        .sync_out(sync_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("waveforms/sync_2ff.vcd");
        $dumpvars(0, sync_2ff_tb);

        rst_n = 0;
        async_in = 0;

        repeat (2) @(posedge clk);
        #1 rst_n = 1;

        @(negedge clk);
        async_in = 5'b00101;

        repeat (2) @(posedge clk);
        #1;

        if (sync_out !== 5'b00101)
            $display("FAIL: Synchronizer output incorrect");
        else
            $display("PASS: Two-stage synchronization successful");

        $display("CDC synchronizer test completed.");
        $finish;
    end

endmodule
