module capture_reset_sync (
    input  wire clk,
    input  wire capture_reset_n,
    output wire reset
);
    reg [1:0] reset_pipe;

    always @(posedge clk or negedge capture_reset_n) begin
        if (!capture_reset_n)
            reset_pipe <= 2'b11;
        else
            reset_pipe <= {reset_pipe[0], 1'b0};
    end

    assign reset = reset_pipe[1];
endmodule
