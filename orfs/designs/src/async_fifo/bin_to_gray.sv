module bin_to_gray #(
    parameter PTR_WIDTH = 5
)(
    input  logic [PTR_WIDTH-1:0] bin_ptr,
    output logic [PTR_WIDTH-1:0] gray_ptr
);

    assign gray_ptr = (bin_ptr >> 1) ^ bin_ptr;

endmodule
