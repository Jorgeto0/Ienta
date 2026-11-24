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
    output wire [15:0] ring_read_word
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

    adc_ring_buffer u_ring (
        .clk             (clk),
        .reset           (reset),
        .write_enable    (sample_valid),
        .sample          (sample),
        .sample_ovr      (sample_ovr),
        .read_enable     (ring_read_enable),
        .read_addr       (ring_read_addr),
        .read_word       (ring_read_word),
        .next_write_addr (),
        .full            ()
    );

    always @(posedge clk) begin
        if (reset)
            count <= 8'd0;
        else
            count <= count + 8'd1;
    end
endmodule
