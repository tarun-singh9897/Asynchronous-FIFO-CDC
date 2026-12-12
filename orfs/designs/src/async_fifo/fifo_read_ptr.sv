module fifo_read_ptr #(
    parameter ADDR_WIDTH = 4
)(
    input  logic                rd_clk,
    input  logic                rst_n,
    input  logic                rd_en,
    output logic [ADDR_WIDTH:0] rd_ptr
);

    always_ff @(posedge rd_clk or negedge rst_n) begin
        if (!rst_n)
            rd_ptr <= '0;
        else if (rd_en)
            rd_ptr <= rd_ptr + 1'b1;
    end

endmodule
