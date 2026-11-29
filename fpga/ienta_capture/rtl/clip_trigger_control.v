module clip_trigger_control #(
    parameter ADDR_WIDTH = 14
) (
    input  wire                  clk,
    input  wire                  reset,
    input  wire                  sample_valid,
    input  wire                  trigger_pulse,
    input  wire [ADDR_WIDTH-1:0] next_write_addr,
    input  wire                  ring_full,
    output wire                  write_enable,
    output reg                   clip_ready,
    output wire                  trigger_eligible,
    output wire                  post_active
);
    localparam PRE_SAMPLES = 1 << (ADDR_WIDTH - 1);
    reg [ADDR_WIDTH-1:0] post_remaining;

    // Before the first wrap, the address equals the number already written.
    wire history_ready = ring_full || next_write_addr[ADDR_WIDTH-1];

    assign write_enable = sample_valid && !reset && !clip_ready;

    assign post_active = (post_remaining != 0);
    assign trigger_eligible = write_enable && history_ready && !post_active;

    always @(posedge clk) begin
        if (reset) begin
            post_remaining <= 0;
            clip_ready <= 1'b0;
        end else if (write_enable) begin
            if (post_remaining != 0) begin
                post_remaining <= post_remaining - 1'b1;
                if (post_remaining == 1)
                    clip_ready <= 1'b1;
            end else if (trigger_pulse && history_ready) begin
                // This edge writes the trigger sample itself.
                post_remaining <= PRE_SAMPLES - 1;
            end
        end
    end
endmodule
