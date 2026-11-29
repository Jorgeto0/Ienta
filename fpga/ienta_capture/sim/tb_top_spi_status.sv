`timescale 1ns/1fs

module tb_top_spi_status;
    reg clk = 0, reset = 1, trigger_in = 0;
    reg release_a = 0, release_b = 0;
    reg cs_n = 1, sclk = 0, mosi = 0;
    wire miso, miso_oe;

    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .clk(clk), .reset(reset), .trigger_in(trigger_in),
        .adc_d0(1'b0), .adc_d1(1'b0), .adc_d2(1'b0), .adc_d3(1'b0),
        .adc_d4(1'b0), .adc_d5(1'b0), .adc_d6(1'b0), .adc_d7(1'b0),
        .adc_d8(1'b0), .adc_d9(1'b0), .adc_d10(1'b0), .adc_d11(1'b0),
        .adc_ovr(1'b0), .release_a(release_a), .release_b(release_b),
        .ring_read_enable(1'b0), .ring_read_bank(1'b0), .ring_read_addr(14'd0),
        .spi_cs_n(cs_n), .spi_sclk(sclk), .spi_mosi(mosi),
        .spi_miso(miso), .spi_miso_oe(miso_oe)
    );

    task automatic spi_byte(input [7:0] tx, output [7:0] rx);
        integer bit_index;
        for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
            mosi = tx[bit_index];
            #125;
            sclk = 1;
            rx[bit_index] = miso;
            #125;
            sclk = 0;
        end
    endtask

    task automatic expect_status(input [7:0] expected);
        reg [7:0] rx;
        cs_n = 0;
        #83;
        if (miso_oe !== 1'b1) $fatal(1, "MISO disabled during STATUS");
        spi_byte(8'h01, rx);
        spi_byte(8'h00, rx);
        if (rx !== expected)
            $fatal(1, "STATUS expected %02h, received %02h", expected, rx);
        cs_n = 1;
        #101;
        if (miso_oe !== 1'b0) $fatal(1, "MISO enabled after deselection");
    endtask

    task automatic trigger_and_finish_clip;
        @(negedge clk);
        trigger_in = 1;
        @(negedge clk);
        trigger_in = 0;
        // Allow pin capture, ring write, and the full post-trigger window.
        repeat (8194) @(posedge clk);
    endtask

    initial begin
        repeat (4) @(negedge clk);
        reset = 0;
        expect_status(8'h00);

        repeat (8194) @(posedge clk);
        trigger_and_finish_clip();
        expect_status(8'h01);

        trigger_and_finish_clip();
        expect_status(8'h03);

        @(negedge clk); release_a = 1;
        @(negedge clk); release_a = 0;
        expect_status(8'h02);

        @(negedge clk); release_b = 1;
        @(negedge clk); release_b = 0;
        expect_status(8'h00);

        $display("PASS: SPI read actual capture-bank status 00 -> 01 -> 03 -> 02 -> 00");
        $finish;
    end
endmodule
