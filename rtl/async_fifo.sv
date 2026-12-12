module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4,
    parameter PTR_WIDTH  = ADDR_WIDTH + 1
)(
    input  logic                  wr_clk,
    input  logic                  rd_clk,
    input  logic                  rst_n,

    input  logic                  wr_en,
    input  logic                  rd_en,

    input  logic [DATA_WIDTH-1:0] wr_data,
    output logic [DATA_WIDTH-1:0] rd_data,

    output logic                  full,
    output logic                  empty
);

    // Binary pointers
    logic [PTR_WIDTH-1:0] wr_ptr_bin;
    logic [PTR_WIDTH-1:0] rd_ptr_bin;

    // Next binary pointers
    logic [PTR_WIDTH-1:0] wr_ptr_bin_next;
    logic [PTR_WIDTH-1:0] rd_ptr_bin_next;

    // Gray-coded pointers
    logic [PTR_WIDTH-1:0] wr_ptr_gray;
    logic [PTR_WIDTH-1:0] rd_ptr_gray;

    logic [PTR_WIDTH-1:0] wr_ptr_gray_next;
    logic [PTR_WIDTH-1:0] rd_ptr_gray_next;

    // Synchronized pointers
    logic [PTR_WIDTH-1:0] rd_ptr_gray_sync;
    logic [PTR_WIDTH-1:0] wr_ptr_gray_sync;

    // Domain-specific synchronized resets
    logic wr_rst_n;
    logic rd_rst_n;

    // Next status flags
    logic full_next;
    logic empty_next;

    // Accepted operations
    logic wr_accept;
    logic rd_accept;

    // Accept operations only when allowed and out of reset
    assign wr_accept = wr_en && !full && wr_rst_n;
    assign rd_accept = rd_en && !empty && rd_rst_n;

    // Synchronize reset deassertion independently in each domain
    reset_sync u_wr_reset_sync (
        .clk(wr_clk),
        .arst_n(rst_n),
        .srst_n(wr_rst_n)
    );

    reset_sync u_rd_reset_sync (
        .clk(rd_clk),
        .arst_n(rst_n),
        .srst_n(rd_rst_n)
    );

    // Calculate next binary pointers
    assign wr_ptr_bin_next = wr_ptr_bin + wr_accept;
    assign rd_ptr_bin_next = rd_ptr_bin + rd_accept;

    // Write pointer
    fifo_write_ptr #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_wr_ptr (
        .wr_clk(wr_clk),
        .rst_n(wr_rst_n),
        .wr_en(wr_accept),
        .wr_ptr(wr_ptr_bin)
    );

    // Read pointer
    fifo_read_ptr #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_rd_ptr (
        .rd_clk(rd_clk),
        .rst_n(rd_rst_n),
        .rd_en(rd_accept),
        .rd_ptr(rd_ptr_bin)
    );

    // Current binary pointers to Gray code
    bin_to_gray #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_wr_gray (
        .bin_ptr(wr_ptr_bin),
        .gray_ptr(wr_ptr_gray)
    );

    bin_to_gray #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_rd_gray (
        .bin_ptr(rd_ptr_bin),
        .gray_ptr(rd_ptr_gray)
    );

    // Next binary pointers to Gray code
    bin_to_gray #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_wr_gray_next (
        .bin_ptr(wr_ptr_bin_next),
        .gray_ptr(wr_ptr_gray_next)
    );

    bin_to_gray #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_rd_gray_next (
        .bin_ptr(rd_ptr_bin_next),
        .gray_ptr(rd_ptr_gray_next)
    );

    // Synchronize read pointer into write clock domain
    sync_2ff #(
        .WIDTH(PTR_WIDTH)
    ) u_sync_rd_to_wr (
        .clk(wr_clk),
        .rst_n(wr_rst_n),
        .async_in(rd_ptr_gray),
        .sync_out(rd_ptr_gray_sync)
    );

    // Synchronize write pointer into read clock domain
    sync_2ff #(
        .WIDTH(PTR_WIDTH)
    ) u_sync_wr_to_rd (
        .clk(rd_clk),
        .rst_n(rd_rst_n),
        .async_in(wr_ptr_gray),
        .sync_out(wr_ptr_gray_sync)
    );

    // Calculate next FULL condition
    fifo_full #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .PTR_WIDTH(PTR_WIDTH)
    ) u_full_detect (
        .wr_ptr_gray_next(wr_ptr_gray_next),
        .rd_ptr_gray_sync(rd_ptr_gray_sync),
        .full(full_next)
    );

    // Calculate next EMPTY condition
    fifo_empty #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_empty_detect (
        .rd_ptr_gray_next(rd_ptr_gray_next),
        .wr_ptr_gray_sync(wr_ptr_gray_sync),
        .empty(empty_next)
    );

    // Register FULL flag in write clock domain
    always_ff @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n)
            full <= 1'b0;
        else
            full <= full_next;
    end

    // Register EMPTY flag in read clock domain
    always_ff @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n)
            empty <= 1'b1;
        else
            empty <= empty_next;
    end

    // Dual-clock FIFO memory
    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_fifo_mem (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .wr_en(wr_accept),
        .rd_en(rd_accept),
        .wr_addr(wr_ptr_bin[ADDR_WIDTH-1:0]),
        .rd_addr(rd_ptr_bin[ADDR_WIDTH-1:0]),
        .wr_data(wr_data),
        .rd_data(rd_data)
    );

endmodule
