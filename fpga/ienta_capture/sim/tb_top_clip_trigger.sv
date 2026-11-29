`timescale 1ns/1fs

module tb_top_clip_trigger;
    localparam DEPTH = 16384;
    localparam HALF = DEPTH / 2;
    localparam TRIGGER_SAMPLE = DEPTH - 1;
    localparam FIRST_SAMPLE = TRIGGER_SAMPLE - HALF;
    localparam LAST_SAMPLE = TRIGGER_SAMPLE + HALF - 1;

    reg clk = 0;
    reg reset = 1;
    reg trigger_in = 0;
    reg [11:0] adc_data = 0;
    reg adc_ovr = 0;
    reg read_enable = 0;
    reg [13:0] read_addr = 0;

    wire clip_ready;
    wire [13:0] clip_start_addr;
    wire [15:0] read_word;

    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .release_a(1'b0), .release_b(1'b0),
        .clk(clk), .reset(reset), .count(),
        .adc_d0(adc_data[0]),   .adc_d1(adc_data[1]),
        .adc_d2(adc_data[2]),   .adc_d3(adc_data[3]),
        .adc_d4(adc_data[4]),   .adc_d5(adc_data[5]),
        .adc_d6(adc_data[6]),   .adc_d7(adc_data[7]),
        .adc_d8(adc_data[8]),   .adc_d9(adc_data[9]),
        .adc_d10(adc_data[10]), .adc_d11(adc_data[11]),
        .adc_ovr(adc_ovr),
        .trigger_in(trigger_in),
        .clip_ready(clip_ready),
        .clip_start_addr(clip_start_addr),
        .ring_read_bank(1'b0),
        .ring_read_enable(read_enable),
        .ring_read_addr(read_addr),
        .ring_read_word(read_word)
    );

    reg [15:0] expected [0:DEPTH-1];
    integer i;

    initial begin
        repeat (2) @(posedge clk);

        // Continue driving the ADC beyond the expected freeze point.
        for (i = 0; i <= LAST_SAMPLE + 4; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            trigger_in = (i == TRIGGER_SAMPLE);
            adc_data = trigger_in ? 12'hA53 : (i ^ (i >> 7));
            adc_ovr = trigger_in;

            if (i >= FIRST_SAMPLE && i <= LAST_SAMPLE)
                expected[i - FIRST_SAMPLE] = {3'b000, adc_ovr, adc_data};

            @(posedge clk);
            #1;
            // The ring writes each sample one clock after pin capture.
            if (clip_ready !== (i >= LAST_SAMPLE + 1))
                $fatal(1, "Unexpected clip_ready at input sample %0d", i);
        end

        if (clip_start_addr !== FIRST_SAMPLE)
            $fatal(1, "Expected start address %0d, got %0d",
                   FIRST_SAMPLE, clip_start_addr);

        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge clk);
            read_enable = 1;
            read_addr = i[13:0];
            @(posedge clk);
            #1;
            if (read_word !== expected[i])
                $fatal(1, "Clip index %0d: expected %04h, got %04h",
                       i, expected[i], read_word);
        end

        $display("PASS: top-level trigger aligned; word 1A53 at clip index 8192; all 16384 words verified");
        $finish;
    end
endmodule
