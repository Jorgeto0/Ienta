`timescale 1ns/1fs

module tb_adc_to_ring;
    reg clk = 0;
    reg reset = 1;
    reg [11:0] data = 12'hBAD;
    reg ovr = 1;
    reg read_enable = 0;
    reg [13:0] read_addr = 0;
    wire [15:0] read_word;

    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .release_a(1'b0), .release_b(1'b0),
        .clk(clk), .reset(reset), .count(),
        .adc_d0(data[0]),   .adc_d1(data[1]),
        .adc_d2(data[2]),   .adc_d3(data[3]),
        .adc_d4(data[4]),   .adc_d5(data[5]),
        .adc_d6(data[6]),   .adc_d7(data[7]),
        .adc_d8(data[8]),   .adc_d9(data[9]),
        .adc_d10(data[10]), .adc_d11(data[11]),
        .adc_ovr(ovr),
        .trigger_in(1'b0),
        .ring_read_bank(1'b0),
        .ring_read_enable(read_enable),
        .ring_read_addr(read_addr),
        .ring_read_word(read_word)
    );

    task automatic drive_sample(input [11:0] value, input flag);
        @(negedge clk);
        reset = 0;
        data = value;
        ovr = flag;
    endtask

    task automatic check_word(input [13:0] address, input [15:0] expected);
        @(negedge clk);
        read_enable = 1;
        read_addr = address;
        @(posedge clk);
        #1;
        if (read_word !== expected)
            $fatal(1, "Address %0d: expected %04h, got %04h",
                   address, expected, read_word);
    endtask

    initial begin
        repeat (2) @(posedge clk);
        drive_sample(12'h123, 0);
        drive_sample(12'h456, 1);
        drive_sample(12'h789, 0);
        drive_sample(12'hABC, 1);

        // Keep acquisition running while reading earlier addresses.
        check_word(0, 16'h0123);
        check_word(1, 16'h1456);
        check_word(2, 16'h0789);
        check_word(3, 16'h1ABC);

        // Restart with a different first word to expose stale data.
        @(negedge clk);
        reset = 1;
        read_enable = 0;
        drive_sample(12'hC35, 1);
        drive_sample(12'h247, 0);
        check_word(0, 16'h1C35);
        check_word(1, 16'h0247);

        $display("PASS: ADC pins to ring readback, first sample, overrange, and restart");
        $finish;
    end
endmodule
