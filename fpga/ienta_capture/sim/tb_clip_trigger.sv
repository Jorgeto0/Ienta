`timescale 1ns/1fs

module tb_clip_trigger;
    localparam ADDR_WIDTH = 14;
    localparam DEPTH = 1 << ADDR_WIDTH;
    localparam HALF = DEPTH / 2;
    // Put the trigger two writes before the physical address wraps.
    localparam TRIGGER_INDEX = DEPTH - 2;
    localparam FIRST = TRIGGER_INDEX - HALF;
    localparam LAST = TRIGGER_INDEX + HALF - 1;

    reg clk = 0;
    reg reset = 1;
    reg sample_valid = 0;
    reg trigger_pulse = 0;
    reg [15:0] stimulus = 0;
    reg read_enable = 0;
    reg [ADDR_WIDTH-1:0] read_addr = 0;
    wire [15:0] read_word;
    wire [ADDR_WIDTH-1:0] next_write_addr;
    wire ring_full, write_enable, clip_ready;

    always #7.8125 clk = ~clk;

    clip_trigger_control #(.ADDR_WIDTH(ADDR_WIDTH)) control (
        .clk(clk), .reset(reset), .sample_valid(sample_valid),
        .trigger_pulse(trigger_pulse), .next_write_addr(next_write_addr),
        .ring_full(ring_full), .write_enable(write_enable), .clip_ready(clip_ready)
    );

    adc_ring_buffer #(.ADDR_WIDTH(ADDR_WIDTH)) ring (
        .clk(clk), .reset(reset), .write_enable(write_enable),
        .sample(stimulus[11:0]), .sample_ovr(stimulus[12]),
        .read_enable(read_enable), .read_addr(read_addr), .read_word(read_word),
        .next_write_addr(next_write_addr), .full(ring_full)
    );

    function automatic [15:0] word_for(input integer index);
        reg [11:0] data;
        begin
            data = index ^ (index >> 7);
            word_for = {3'b000, index[3], data};
        end
    endfunction

    integer i;
    reg [ADDR_WIDTH-1:0] oldest;

    initial begin
        repeat (2) @(posedge clk);
        for (i = 0; i <= LAST + 4; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            sample_valid = 1;
            stimulus = word_for(i);
            // Early pulse, accepted trigger, then a repeat during post-capture.
            trigger_pulse = (i == 7 || i == TRIGGER_INDEX || i == TRIGGER_INDEX + 2);

            @(posedge clk);
            #1;
            if (clip_ready !== (i >= LAST))
                $fatal(1, "Unexpected clip_ready at sample %0d", i);
        end

        oldest = next_write_addr;
        if (oldest !== FIRST || ring_full !== 1'b1)
            $fatal(1, "Expected oldest address %0d, got %0d", FIRST, oldest);

        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge clk);
            read_enable = 1;
            read_addr = (oldest + i) % DEPTH;
            @(posedge clk);
            #1;
            if (read_word !== word_for(FIRST + i))
                $fatal(1, "Clip index %0d: expected %04h, got %04h",
                       i, word_for(FIRST + i), read_word);
        end

        $display("PASS: all 16384 clip words match; trigger at index 8192; wrap and freeze verified");
        $finish;
    end
endmodule
