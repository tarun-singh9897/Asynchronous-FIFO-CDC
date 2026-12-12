module fifo_empty #(
    parameter PTR_WIDTH = 5
)(
    input  logic [PTR_WIDTH-1:0] rd_ptr_gray_next,
    input  logic [PTR_WIDTH-1:0] wr_ptr_gray_sync,
    output logic                empty
);

    // FIFO is empty when the next read pointer
    // equals the synchronized write pointer.
    assign empty = (rd_ptr_gray_next == wr_ptr_gray_sync);

endmodule
