module fifo_full #(
    parameter ADDR_WIDTH = 4,
    parameter PTR_WIDTH  = ADDR_WIDTH + 1
)(
    input  logic [PTR_WIDTH-1:0] wr_ptr_gray_next,
    input  logic [PTR_WIDTH-1:0] rd_ptr_gray_sync,
    output logic                full
);

    logic [PTR_WIDTH-1:0] rd_ptr_gray_compare;

    // Invert the two most significant bits
    // of the synchronized read pointer.
    assign rd_ptr_gray_compare = {
        ~rd_ptr_gray_sync[PTR_WIDTH-1:PTR_WIDTH-2],
         rd_ptr_gray_sync[PTR_WIDTH-3:0]
    };

    // FIFO is full when the next write pointer
    // matches the modified synchronized read pointer.
    assign full = (wr_ptr_gray_next == rd_ptr_gray_compare);

endmodule
