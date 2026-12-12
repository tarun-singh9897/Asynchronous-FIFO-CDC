module sync_2ff #(
    parameter WIDTH = 5
)(
    input  logic             clk,
    input  logic             rst_n,
    input  logic [WIDTH-1:0] async_in,
    (* ASYNC_REG = "TRUE" *) output logic [WIDTH-1:0] sync_out
);

    (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] sync_stage1;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_stage1 <= '0;
            sync_out    <= '0;
        end
        else begin
            sync_stage1 <= async_in;
            sync_out    <= sync_stage1;
        end
    end

endmodule
