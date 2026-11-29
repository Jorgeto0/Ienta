module ienta_capture (
    input  wire       clk,
    input  wire       reset,
    output reg  [7:0] count,
    input  wire       adc_d0, adc_d1, adc_d2, adc_d3,
    input  wire       adc_d4, adc_d5, adc_d6, adc_d7,
    input  wire       adc_d8, adc_d9, adc_d10, adc_d11,
    input  wire       adc_ovr,
    input  wire       ring_read_enable,
    input  wire [13:0] ring_read_addr,
    output wire [15:0] ring_read_word,
    input  wire        trigger_in,
    output wire        clip_ready,
    output wire [13:0] clip_start_addr,
    input  wire        ring_read_bank,
    output wire        clip_ready_b,
    input  wire        release_a,
    input  wire        release_b,
    input  wire        spi_cs_n,
    input  wire        spi_sclk,
    input  wire        spi_mosi,
    output wire        spi_miso,
    output wire        spi_miso_oe
);
    wire [11:0] sample;
    wire        sample_ovr;

    adc_capture u_adc_capture (
        .clk        (clk),
        .adc_d0     (adc_d0),
        .adc_d1     (adc_d1),
        .adc_d2     (adc_d2),
        .adc_d3     (adc_d3),
        .adc_d4     (adc_d4),
        .adc_d5     (adc_d5),
        .adc_d6     (adc_d6),
        .adc_d7     (adc_d7),
        .adc_d8     (adc_d8),
        .adc_d9     (adc_d9),
        .adc_d10    (adc_d10),
        .adc_d11    (adc_d11),
        .adc_ovr    (adc_ovr),
        .sample     (sample),
        .sample_ovr (sample_ovr)
    );

    // The capture register supplies the previous clock edge's sample.
    reg sample_valid;
    always @(posedge clk) begin
        if (reset)
            sample_valid <= 1'b0;
        else
            sample_valid <= 1'b1;
    end

    wire spi_trigger_pulse;
    reg trigger_for_sample;
    always @(posedge clk) begin
        if (reset)
            trigger_for_sample <= 1'b0;
        else
            trigger_for_sample <= trigger_in || spi_trigger_pulse;
    end

    // Release is synchronous and valid only for a frozen bank.
    wire spi_release_a, spi_release_b;
    wire reset_a = reset || ((release_a || spi_release_a) && clip_ready);
    wire reset_b = reset || ((release_b || spi_release_b) && clip_ready_b);
    wire write_a, write_b;
    wire full_a, full_b;
    wire [13:0] next_a, next_b;
    wire [15:0] word_a, word_b;

    // clip_start_addr retains its original meaning for bank A.
    assign clip_start_addr = next_a;

    wire spi_read_request;
    wire spi_read_bank;
    wire [13:0] spi_read_index;

    wire read_enable = spi_read_request || ring_read_enable;
    wire selected_bank = spi_read_request ? spi_read_bank : ring_read_bank;
    wire [13:0] selected_index = spi_read_request ? spi_read_index : ring_read_addr;

    // Live reads use physical addresses. Frozen reads use clip indices.
    wire [13:0] address_a = clip_ready   ? next_a + selected_index : selected_index;
    wire [13:0] address_b = clip_ready_b ? next_b + selected_index : selected_index;

    dual_clip_control u_trigger (
        .clk(clk), .reset_a(reset_a), .reset_b(reset_b),
        .sample_valid(sample_valid), .trigger_pulse(trigger_for_sample),
        .next_addr_a(next_a), .full_a(full_a),
        .write_a(write_a), .ready_a(clip_ready),
        .next_addr_b(next_b), .full_b(full_b),
        .write_b(write_b), .ready_b(clip_ready_b)
    );

    adc_ring_buffer u_ring_a (
        .clk(clk), .reset(reset_a), .write_enable(write_a),
        .sample(sample), .sample_ovr(sample_ovr),
        .read_enable(read_enable && !selected_bank),
        .read_addr(address_a), .read_word(word_a),
        .next_write_addr(next_a), .full(full_a)
    );

    adc_ring_buffer u_ring_b (
        .clk(clk), .reset(reset_b), .write_enable(write_b),
        .sample(sample), .sample_ovr(sample_ovr),
        .read_enable(read_enable && selected_bank),
        .read_addr(address_b), .read_word(word_b),
        .next_write_addr(next_b), .full(full_b)
    );

    reg read_bank_q;
    always @(posedge clk) begin
        if (reset)
            read_bank_q <= 1'b0;
        else if (read_enable)
            read_bank_q <= selected_bank;
    end

    assign ring_read_word = read_bank_q ? word_b : word_a;

    always @(posedge clk) begin
        if (reset)
            count <= 8'd0;
        else
            count <= count + 8'd1;
    end
    clip_spi u_spi (
        .clk(clk), .reset(reset),
        .spi_cs_n(spi_cs_n), .spi_sclk(spi_sclk), .spi_mosi(spi_mosi),
        .spi_miso(spi_miso), .spi_miso_oe(spi_miso_oe),
        .ready_a(clip_ready), .ready_b(clip_ready_b),
        .read_request(spi_read_request), .read_bank(spi_read_bank),
        .read_index(spi_read_index), .read_word(ring_read_word),
        .release_a_pulse(spi_release_a), .release_b_pulse(spi_release_b),
        .trigger_pulse(spi_trigger_pulse)
    );
endmodule
