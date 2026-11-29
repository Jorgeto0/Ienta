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
    wire eligible_a, eligible_b;
    wire post_a, post_b;
    reg prefer_b;

    wire trigger_available = trigger_pulse && !post_a && !post_b;
    wire accept_a = trigger_available && eligible_a && (!eligible_b || !prefer_b);
    wire accept_b = trigger_available && eligible_b && (!eligible_a || prefer_b);

    // Global reset arrives on both bank resets. A single-bank release
    // preserves the turn of the bank that has been collecting history.
    always @(posedge clk) begin
        if (reset_a && reset_b)
            prefer_b <= 1'b0;
        else if (accept_a || accept_b)
            prefer_b <= accept_a;
    end
    clip_trigger_control #(.ADDR_WIDTH(ADDR_WIDTH)) control_a (
        .clk(clk), .reset(reset_a), .sample_valid(sample_valid),
        .trigger_pulse(accept_a),
        .next_write_addr(next_addr_a), .ring_full(full_a),
        .write_enable(write_a), .clip_ready(ready_a),
        .trigger_eligible(eligible_a), .post_active(post_a)
    );

    clip_trigger_control #(.ADDR_WIDTH(ADDR_WIDTH)) control_b (
        .clk(clk), .reset(reset_b), .sample_valid(sample_valid),
        .trigger_pulse(accept_b),
        .next_write_addr(next_addr_b), .ring_full(full_b),
        .write_enable(write_b), .clip_ready(ready_b),
        .trigger_eligible(eligible_b), .post_active(post_b)
    );
endmodule
