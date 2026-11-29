`timescale 1ns/1fs

module tb_top_spi_read;
    localparam DEPTH = 16384;
    localparam HALF = DEPTH / 2;
    localparam TRIGGER_AT = DEPTH - 1;
    localparam FIRST = TRIGGER_AT - HALF;

    reg clk = 0, reset = 1, trigger_in = 0;
    reg [11:0] adc = 0;
    reg ovr = 0;
    reg cs_n = 1, sclk = 0, mosi = 0;
    wire miso;
    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .clk(clk), .reset(reset), .trigger_in(trigger_in),
        .adc_d0(adc[0]), .adc_d1(adc[1]), .adc_d2(adc[2]), .adc_d3(adc[3]),
        .adc_d4(adc[4]), .adc_d5(adc[5]), .adc_d6(adc[6]), .adc_d7(adc[7]),
        .adc_d8(adc[8]), .adc_d9(adc[9]), .adc_d10(adc[10]), .adc_d11(adc[11]),
        .adc_ovr(ovr), .release_a(1'b0), .release_b(1'b0),
        .ring_read_enable(1'b0), .ring_read_bank(1'b0), .ring_read_addr(14'd0),
        .spi_cs_n(cs_n), .spi_sclk(sclk), .spi_mosi(mosi), .spi_miso(miso)
    );

    function automatic [15:0] input_word(input integer n);
        reg [11:0] data;
        data = n ^ (n >> 6);
        input_word = {3'b000, (n % 7 == 1), data};
    endfunction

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

    task automatic select_device;
        cs_n = 0;
        #83;
    endtask

    task automatic deselect_device;
        cs_n = 1;
        #101;
    endtask

    task automatic expect_status(input [7:0] expected);
        reg [7:0] rx;
        select_device();
        spi_byte(8'h01, rx);
        spi_byte(8'h00, rx);
        deselect_device();
        if (rx !== expected)
            $fatal(1, "Expected STATUS %02h, got %02h", expected, rx);
    endtask

    task automatic begin_read(input [7:0] bank_id, input [15:0] index);
        reg [7:0] ignored;
        select_device();
        spi_byte(8'h02, ignored);
        spi_byte(bank_id, ignored);
        spi_byte(index[15:8], ignored);
        spi_byte(index[7:0], ignored);
    endtask

    task automatic expect_word(input integer index, input [15:0] expected);
        reg [7:0] hi, lo;
        spi_byte(8'h00, hi);
        spi_byte(8'h00, lo);
        if ({hi, lo} !== expected)
            $fatal(1, "SPI READ index %0d: expected %04h, got %02h%02h",
                   index, expected, hi, lo);
    endtask

    localparam B_BASE = 50003;
    task automatic release_bank(input [7:0] bank_id);
        reg [7:0] ignored;
        select_device();
        spi_byte(8'h03, ignored);
        spi_byte(bank_id, ignored);
        deselect_device();
    endtask

    integer i;
    reg [15:0] stimulus;
    reg [7:0] partial;
    initial begin
        repeat (3) @(negedge clk);
        for (i = 0; i <= TRIGGER_AT + HALF + 2; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            stimulus = input_word(i);
            adc = stimulus[11:0];
            ovr = stimulus[12];
            trigger_in = (i == TRIGGER_AT);
        end

        expect_status(8'h01);
        begin_read(0, 0);
        spi_byte(8'h00, partial);  // Abort between the two bytes of word zero.
        deselect_device();
        expect_status(8'h01);

        begin_read(0, 0);
        for (i = 0; i < DEPTH; i = i + 1)
            expect_word(i, input_word(FIRST + i));
        expect_word(DEPTH, 16'h0000);
        deselect_device();

        begin_read(0, HALF);
        expect_word(HALF, input_word(TRIGGER_AT));
        deselect_device();
        expect_status(8'h01);

        $display("PASS: aborted SPI READ, full clip retry, byte order, indexed restart, and end-of-clip zero");
        // B is still collecting. Even a valid bank number must return zero.
        begin_read(1, 0);
        expect_word(0, 16'h0000);
        deselect_device();

        // Drive a fresh sequence long enough to replace all of B's history.
        for (i = 0; i <= TRIGGER_AT + HALF + 2; i = i + 1) begin
            @(negedge clk);
            stimulus = input_word(B_BASE + i);
            adc = stimulus[11:0];
            ovr = stimulus[12];
            trigger_in = (i == TRIGGER_AT);
        end
        expect_status(8'h03);

        begin_read(1, 0);
        for (i = 0; i < DEPTH; i = i + 1)
            expect_word(i, input_word(B_BASE + FIRST + i));
        expect_word(DEPTH, 16'h0000);
        deselect_device();

        // Bank 2 is invalid; index 0x4000 is one past the last valid word.
        begin_read(2, 0);
        expect_word(0, 16'h0000);
        deselect_device();
        begin_read(1, 16'h4000);
        expect_word(DEPTH, 16'h0000);
        deselect_device();

        // Select A again: its original first word must still be readable.
        begin_read(0, 0);
        expect_word(0, input_word(FIRST));
        deselect_device();
        expect_status(8'h03);

        $display("PASS: full bank B SPI read, return to A, and zero for active bank, invalid bank, and invalid index");
        // Send seven zero bits of bank A's ID, then abort before the eighth.
        select_device();
        spi_byte(8'h03, partial);
        repeat (7) begin
            mosi = 0;
            #125; sclk = 1;
            #125; sclk = 0;
        end
        deselect_device();
        expect_status(8'h03);

        // An invalid bank must also leave both clips available.
        release_bank(8'h02);
        expect_status(8'h03);

        release_bank(8'h00);
        expect_status(8'h02);

        // Releasing A must preserve B's entire frozen clip.
        begin_read(1, 0);
        for (i = 0; i < DEPTH; i = i + 1)
            expect_word(i, input_word(B_BASE + FIRST + i));
        deselect_device();

        release_bank(8'h01);
        expect_status(8'h00);
        $display("PASS: SPI RELEASE rejects partial and invalid commands; releasing A preserves all 16384 B words");
        // Both banks have been released. Use a known ADC word for this
        // diagnostic transaction, and keep the external trigger inactive.
        @(negedge clk);
        trigger_in = 0;
        adc = 12'h5A3;
        ovr = 1;
        repeat (DEPTH + 2) @(posedge clk);

        // First seven bits of 0x04, MSB first: 0000010.
        select_device();
        for (i = 7; i >= 1; i = i - 1) begin
            mosi = (8'h04 >> i) & 1;
            #125; sclk = 1;
            #125; sclk = 0;
        end
        deselect_device();
        repeat (HALF + 4) @(posedge clk);
        expect_status(8'h00);

        select_device();
        spi_byte(8'h04, partial);
        // Keep CS asserted past A's freeze. A repeated opcode in this
        // same transaction must not start a second clip in bank B.
        repeat (HALF + 4) @(posedge clk);
        spi_byte(8'h04, partial);
        spi_byte(8'h04, partial);
        deselect_device();
        repeat (HALF + 4) @(posedge clk);
        expect_status(8'h01);

        begin_read(0, HALF);
        expect_word(HALF, 16'h15A3);
        deselect_device();
        release_bank(0);
        expect_status(8'h00);
        $display("PASS: SPI TRIGGER rejects seven bits, captures once per selection, and supports read and release");
        begin : check_spi_trigger_alignment
            integer n;
            integer pulse_count;
            reg [15:0] previous_word, before_trigger, at_trigger, after_trigger;
            reg take_next;

            // Reset arbitration so the first accepted trigger selects A.
            @(negedge clk);
            reset = 1;
            trigger_in = 0;
            repeat (3) @(negedge clk);
            reset = 0;
            pulse_count = 0;
            take_next = 0;
            previous_word = 0;

            fork
                begin
                    // Drive on falling edges, leaving the ADC pins stable
                    // when the capture register samples on rising edges.
                    for (n = 0; n < DEPTH + 1024; n = n + 1) begin
                        @(negedge clk);
                        adc = n[11:0];
                        ovr = n[0];
                    end
                end
                begin
                    repeat (HALF + 32) @(posedge clk);
                    select_device();
                    spi_byte(8'h04, partial);
                    deselect_device();
                end
                begin
                    repeat (DEPTH + 1026) begin
                        @(posedge clk);
                        if (take_next) begin
                            after_trigger = {3'b000, ovr, adc};
                            take_next = 0;
                        end
                        if (dut.spi_trigger_pulse === 1'b1) begin
                            pulse_count = pulse_count + 1;
                            before_trigger = previous_word;
                            at_trigger = {3'b000, ovr, adc};
                            take_next = 1;
                        end
                        previous_word = {3'b000, ovr, adc};
                    end
                end
            join

            if (pulse_count != 1)
                $fatal(1, "Expected one decoded SPI trigger pulse, saw %0d", pulse_count);
            expect_status(8'h01);
            begin_read(0, HALF - 1);
            expect_word(HALF - 1, before_trigger);
            expect_word(HALF,     at_trigger);
            expect_word(HALF + 1, after_trigger);
            deselect_device();
            $display("PASS: SPI trigger aligned to ADC pins at clip indices 8191, 8192, and 8193");
        end
        $finish;
    end
endmodule
