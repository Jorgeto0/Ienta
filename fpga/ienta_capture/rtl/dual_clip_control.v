module dual_clip_control #(
    parameter ADDR_WIDTH = 14
) (
    input  wire                  clk,
    input  wire                  reset_a,
    input  wire                  reset_b,
    input  wire                  sample_valid,
    input  wire                  trigger_pulse,

    input  wire [ADDR_WIDTH-1:0] next_addr_a,
    input  wire                  full_a,
    output wire                  write_a,
    output wire                  ready_a,

    input  wire [ADDR_WIDTH-1:0] next_addr_b,
    input  wire                  full_b,
    output wire                  write_b,
    output wire                  ready_b
);
    // Both banks collect history. B accepts triggers after A has frozen.
    clip_trigger_control #(.ADDR_WIDTH(ADDR_WIDTH)) control_a (
        .clk(clk), .reset(reset_a), .sample_valid(sample_valid),
        .trigger_pulse(trigger_pulse && !ready_a),
        .next_write_addr(next_addr_a), .ring_full(full_a),
        .write_enable(write_a), .clip_ready(ready_a)
    );

    clip_trigger_control #(.ADDR_WIDTH(ADDR_WIDTH)) control_b (
        .clk(clk), .reset(reset_b), .sample_valid(sample_valid),
        .trigger_pulse(trigger_pulse && ready_a),
        .next_write_addr(next_addr_b), .ring_full(full_b),
        .write_enable(write_b), .clip_ready(ready_b)
    );
endmodule
