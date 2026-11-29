`timescale 1ns/1fs

module tb_ienta_board_clip;
    localparam DEPTH = 16384;
    localparam HALF = DEPTH / 2;
    reg clk = 0, reset_n = 1;
    reg cs_n = 1, sclk = 0, mosi = 0;
    reg [11:0] adc = 0;
    reg ovr = 0;
    wire miso, miso_oe;
    always #7.8125 clk = ~clk;

    ienta_board dut (
        .clk(clk), .capture_reset_n(reset_n),
        .adc_d0(adc[0]), .adc_d1(adc[1]), .adc_d2(adc[2]), .adc_d3(adc[3]),
        .adc_d4(adc[4]), .adc_d5(adc[5]), .adc_d6(adc[6]), .adc_d7(adc[7]),
        .adc_d8(adc[8]), .adc_d9(adc[9]), .adc_d10(adc[10]), .adc_d11(adc[11]),
        .adc_ovr(ovr), .spi_cs_n(cs_n), .spi_sclk(sclk), .spi_mosi(mosi),
        .spi_miso(miso), .spi_miso_oe(miso_oe)
    );

    task automatic spi_byte(input [7:0] tx, output [7:0] rx);
        integer b;
        for (b = 7; b >= 0; b = b - 1) begin
            mosi = tx[b];
            #125;
            sclk = 1;
            if (miso_oe !== 1'b1) $fatal(1, "MISO disabled during transfer");
            rx[b] = miso;
            #125;
            sclk = 0;
        end
    endtask

    task automatic deselect;
        cs_n = 1;
        #101;
        if (miso_oe !== 1'b0) $fatal(1, "MISO enabled after deselection");
    endtask

    task automatic status(input [7:0] expected);
        reg [7:0] rx;
        cs_n = 0; #83;
        spi_byte(8'h01, rx);
        spi_byte(0, rx);
        deselect();
        if (rx !== expected)
            $fatal(1, "Expected STATUS %02h, got %02h", expected, rx);
    endtask

    // The low 12 bits advance by one per ADC clock. Overrange toggles
    // with bit 12, giving an independently predictable 13-bit sequence.
    reg [12:0] sequence_word = 0;
    always @(negedge clk) begin
        sequence_word = sequence_word + 1'b1;
        {ovr, adc} = sequence_word;
    end

    integer i;
    reg [7:0] rx, hi, lo;
    reg [12:0] at_last_opcode_bit, trigger_word, expected_word;
    initial begin
        #2; reset_n = 0;
        repeat (3) @(negedge clk);
        #1; reset_n = 1;
        repeat (HALF + 32) @(posedge clk);
        status(8'h00);

        cs_n = 0; #83;
        // Capture a board-pin reference at the final rising SCLK edge.
        fork
            spi_byte(8'h04, rx);
            begin
                repeat (8) @(posedge sclk);
                at_last_opcode_bit = {ovr, adc};
            end
        join
        deselect();
        repeat (HALF + 16) @(posedge clk);
        status(8'h01);

        cs_n = 0; #83;
        spi_byte(8'h02, rx);
        spi_byte(0, rx);  // Bank A
        spi_byte(0, rx);  // Start index, high byte
        spi_byte(0, rx);  // Start index, low byte

        for (i = 0; i < DEPTH; i = i + 1) begin
            spi_byte(0, hi);
            spi_byte(0, lo);
            if (i == 0) begin
                expected_word = {hi[4:0], lo};
                // With 13-bit rollover, the trigger word is HALF samples later.
                trigger_word = expected_word + HALF;
                // Allow synchronization latency relative to the external SCLK.
                // The core-level test separately checks exact decoded-edge alignment.
                if ((^trigger_word === 1'bx) ||
                    (13'(trigger_word - at_last_opcode_bit) > 13'd8))
                    $fatal(1, "Clip outside trigger window: SCLK sample %04h, trigger %04h",
                           at_last_opcode_bit, trigger_word);
            end
            if ({hi, lo} !== {3'b000, expected_word})
                $fatal(1, "Clip index %0d: expected %04h, got %02h%02h",
                       i, expected_word, hi, lo);
            expected_word = expected_word + 1'b1;
        end
        deselect();

        cs_n = 0; #83;
        spi_byte(8'h03, rx);
        spi_byte(0, rx);
        deselect();
        status(8'h00);
        $display("PASS: board pins verified reset, SPI trigger, full ADC clip, and release");
        $finish;
    end
endmodule
