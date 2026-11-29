`timescale 1ns/1ps

module tb_dual_clip_control #(parameter AW = 4);
    localparam DEPTH = 1 << AW;
    localparam HALF = DEPTH / 2;
    localparam TRIGGER_A = DEPTH - 1;
    localparam FREEZE_A = TRIGGER_A + HALF - 1;
    localparam TRIGGER_B = FREEZE_A + 1;
    localparam FREEZE_B = TRIGGER_B + HALF - 1;

    reg clk = 0;
    reg reset = 1;
    reg valid = 0;
    reg trigger = 0;
    reg [11:0] sample = 0;
    reg read_enable = 0;
    reg [AW-1:0] index = 0;
    always #5 clk = ~clk;

    wire [AW-1:0] next_a, next_b;
    wire full_a, full_b, write_a, write_b, ready_a, ready_b;
    wire [15:0] word_a, word_b;
    wire [AW-1:0] read_addr_a = next_a + index;
    wire [AW-1:0] read_addr_b = next_b + index;

    dual_clip_control #(.ADDR_WIDTH(AW)) dut (
        .clk(clk), .reset_a(reset), .reset_b(reset), .sample_valid(valid), .trigger_pulse(trigger),
        .next_addr_a(next_a), .full_a(full_a), .write_a(write_a), .ready_a(ready_a),
        .next_addr_b(next_b), .full_b(full_b), .write_b(write_b), .ready_b(ready_b)
    );

    adc_ring_buffer #(.ADDR_WIDTH(AW)) bank_a (
        .clk(clk), .reset(reset), .write_enable(write_a),
        .sample(sample), .sample_ovr(1'b0),
        .read_enable(read_enable), .read_addr(read_addr_a), .read_word(word_a),
        .next_write_addr(next_a), .full(full_a)
    );
    adc_ring_buffer #(.ADDR_WIDTH(AW)) bank_b (
        .clk(clk), .reset(reset), .write_enable(write_b),
        .sample(sample), .sample_ovr(1'b0),
        .read_enable(read_enable), .read_addr(read_addr_b), .read_word(word_b),
        .next_write_addr(next_b), .full(full_b)
    );

    // Fold the sample number into the ADC width so successive 4096-word
    // regions have different patterns at production depth.
    function automatic [11:0] sample_at(input integer n);
        sample_at = n ^ (n >> 5);
    endfunction

    integer i;
    initial begin
        repeat (2) @(posedge clk);

        // Continue sending samples and a trigger after both banks freeze.
        for (i = 0; i <= FREEZE_B + 10; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            valid = 1;
            sample = sample_at(i);
            trigger = (i == TRIGGER_A || i == TRIGGER_A + HALF / 2 ||
                       i == TRIGGER_B || i == FREEZE_B + 5);
            @(posedge clk);
            #1;
            if (ready_a !== (i >= FREEZE_A) || ready_b !== (i >= FREEZE_B))
                $fatal(1, "Wrong freeze edge at sample %0d: ready_a=%b ready_b=%b",
                       i, ready_a, ready_b);
        end

        // Compute expected words from the input sequence independently
        // of the RAM pointers. Index HALF is the trigger in each clip.
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge clk);
            trigger = 0;
            read_enable = 1;
            index = i;
            @(posedge clk);
            #1;
            if (word_a !== {4'b0, sample_at(TRIGGER_A - HALF + i)} ||
                word_b !== {4'b0, sample_at(TRIGGER_B - HALF + i)})
                $fatal(1, "Depth %0d, index %0d: got A=%04h B=%04h",
                       DEPTH, i, word_a, word_b);
        end

        $display("PASS: %0d words per bank; immediate trigger handoff and both complete clips verified", DEPTH);
        $finish;
    end
endmodule
