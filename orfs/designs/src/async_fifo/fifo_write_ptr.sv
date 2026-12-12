module fifo_write_ptr #(
    parameter ADDR_WIDTH = 4
)(
    input  logic                wr_clk,
    input  logic                rst_n,
    input  logic                wr_en,
    output logic [ADDR_WIDTH:0] wr_ptr
);

    always_ff @(posedge wr_clk or negedge rst_n) begin
        if (!rst_n)
            wr_ptr <= '0;
        else if (wr_en)
            wr_ptr <= wr_ptr + 1'b1;
    end

endmodule

