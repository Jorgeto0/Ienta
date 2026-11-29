`timescale 1ns/1ps

module tb_ienta_board_reset;
    reg clk = 0, capture_reset_n = 1, cs_n = 1;
    wire miso_oe;

    ienta_board dut (
        .clk(clk), .capture_reset_n(capture_reset_n),
        .adc_d0(1'b0), .adc_d1(1'b0), .adc_d2(1'b0), .adc_d3(1'b0),
        .adc_d4(1'b0), .adc_d5(1'b0), .adc_d6(1'b0), .adc_d7(1'b0),
        .adc_d8(1'b0), .adc_d9(1'b0), .adc_d10(1'b0), .adc_d11(1'b0),
        .adc_ovr(1'b0), .spi_cs_n(cs_n), .spi_sclk(1'b0),
        .spi_mosi(1'b0), .spi_miso(), .spi_miso_oe(miso_oe)
    );

    task automatic clock_edge;
        #5; clk = 1;
        #5; clk = 0;
    endtask

    initial begin
        // Select the FPGA so reset is the only thing keeping MISO disabled.
        #2; cs_n = 0;
        capture_reset_n = 0;
        #1;
        if (miso_oe !== 0) $fatal(1, "MISO enabled during startup reset");

        capture_reset_n = 1;
        #20;
        if (miso_oe !== 0) $fatal(1, "MISO enabled while ADC clock stopped");
        clock_edge();
        if (miso_oe !== 0) $fatal(1, "MISO enabled after only one edge");
        clock_edge();
        if (miso_oe !== 1) $fatal(1, "Selected MISO did not enable after release");

        cs_n = 1;
        #1;
        if (miso_oe !== 0) $fatal(1, "Deselected MISO still enabled");
        cs_n = 0;
        #1;
        if (miso_oe !== 1) $fatal(1, "Selected MISO did not re-enable");

        // The MCU can force the pad to release even when clk stops again.
        capture_reset_n = 0;
        #1;
        if (miso_oe !== 0) $fatal(1, "Warm reset did not release MISO");

        $display("PASS: board reset reaches SPI; selected MISO waits for two ADC edges and releases on clock-stopped reset");
        $finish;
    end
endmodule
