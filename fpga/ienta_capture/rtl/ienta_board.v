module ienta_board (
    input  wire clk,
    input  wire capture_reset_n,
    input  wire adc_d0, adc_d1, adc_d2, adc_d3,
    input  wire adc_d4, adc_d5, adc_d6, adc_d7,
    input  wire adc_d8, adc_d9, adc_d10, adc_d11,
    input  wire adc_ovr,
    input  wire spi_cs_n,
    input  wire spi_sclk,
    input  wire spi_mosi,
    output wire spi_miso,
    output wire spi_miso_oe
);
    wire capture_reset;

    capture_reset_sync u_reset (
        .clk(clk),
        .capture_reset_n(capture_reset_n),
        .reset(capture_reset)
    );

    ienta_capture u_capture (
        .clk(clk), .reset(capture_reset),
        .adc_d0(adc_d0), .adc_d1(adc_d1),
        .adc_d2(adc_d2), .adc_d3(adc_d3),
        .adc_d4(adc_d4), .adc_d5(adc_d5),
        .adc_d6(adc_d6), .adc_d7(adc_d7),
        .adc_d8(adc_d8), .adc_d9(adc_d9),
        .adc_d10(adc_d10), .adc_d11(adc_d11),
        .adc_ovr(adc_ovr),
        .spi_cs_n(spi_cs_n), .spi_sclk(spi_sclk),
        .spi_mosi(spi_mosi), .spi_miso(spi_miso),
        .spi_miso_oe(spi_miso_oe),
        .trigger_in(1'b0),
        .release_a(1'b0), .release_b(1'b0),
        .ring_read_enable(1'b0), .ring_read_bank(1'b0),
        .ring_read_addr(14'd0),
        .ring_read_word(), .clip_ready(), .clip_ready_b(),
        .clip_start_addr(), .count()
    );
endmodule
