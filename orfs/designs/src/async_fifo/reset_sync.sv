module reset_sync (
    input  logic clk,
    input  logic arst_n,
    output logic srst_n
);

    (* ASYNC_REG = "TRUE" *) logic [1:0] reset_pipe;

    always_ff @(posedge clk or negedge arst_n) begin
        if (!arst_n)
            reset_pipe <= 2'b00;
        else
            reset_pipe <= {reset_pipe[0], 1'b1};
    end

    assign srst_n = reset_pipe[1];

endmodule
