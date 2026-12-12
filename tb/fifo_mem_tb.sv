`timescale 1ns/1ps

module fifo_mem_tb;

    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 4;

    logic wr_clk;
    logic rd_clk;

    logic wr_en;
    logic rd_en;

    logic [ADDR_WIDTH-1:0] wr_addr;
    logic [ADDR_WIDTH-1:0] rd_addr;

    logic [DATA_WIDTH-1:0] wr_data;
    logic [DATA_WIDTH-1:0] rd_data;

    // DUT
    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_addr(wr_addr),
        .rd_addr(rd_addr),
        .wr_data(wr_data),
        .rd_data(rd_data)
    );

    // Write clock: 10 ns period
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;

    // Read clock: 14 ns period
    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;

    initial begin

        wr_en = 0;
        rd_en = 0;
        wr_addr = 0;
        rd_addr = 0;
        wr_data = 0;

        $dumpfile("waveforms/fifo_mem.vcd");
        $dumpvars(0, fifo_mem_tb);

        // Write data into memory address 2
        @(negedge wr_clk);
        wr_en = 1;
        wr_addr = 2;
        wr_data = 8'hA5;

        @(negedge wr_clk);
        wr_en = 0;

        // Read data from memory address 2
        @(negedge rd_clk);
        rd_en = 1;
        rd_addr = 2;

        @(posedge rd_clk);
        #1;

        if (rd_data === 8'hA5)
            $display("PASS: Data read correctly = %h", rd_data);
        else
            $display("FAIL: Expected A5, Received %h", rd_data);

        @(negedge rd_clk);
        rd_en = 0;

        #10;
        $finish;

    end

endmodule

