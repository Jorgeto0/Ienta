`timescale 1ns/1fs

module tb_adc_capture;
    reg clk = 0;
    reg [11:0] adc_data = 0;
    reg adc_ovr = 0;
    wire [11:0] sample;
    wire sample_ovr;

    always #7.8125 clk = ~clk;  // 64 MHz

    adc_capture dut (
        .clk(clk),
        .adc_d0(adc_data[0]),   .adc_d1(adc_data[1]),
        .adc_d2(adc_data[2]),   .adc_d3(adc_data[3]),
        .adc_d4(adc_data[4]),   .adc_d5(adc_data[5]),
        .adc_d6(adc_data[6]),   .adc_d7(adc_data[7]),
        .adc_d8(adc_data[8]),   .adc_d9(adc_data[9]),
        .adc_d10(adc_data[10]), .adc_d11(adc_data[11]),
        .adc_ovr(adc_ovr),
        .sample(sample),
        .sample_ovr(sample_ovr)
    );

    task check_capture(input [11:0] next_data, input next_ovr);
        reg [12:0] previous;
        @(negedge clk);
        previous = {sample_ovr, sample};
        adc_data = next_data;
        adc_ovr = next_ovr;

        #1;
        if ({sample_ovr, sample} !== previous)
            $fatal(1, "Output changed before rising edge");

        @(posedge clk);
        #1;  // Allow the register update to settle.
        if ({sample_ovr, sample} !== {next_ovr, next_data})
            $fatal(1, "Expected %03h/ovr=%b, got %03h/ovr=%b",
                   next_data, next_ovr, sample, sample_ovr);
    endtask

    integer bit_index;
    initial begin
        for (bit_index = 0; bit_index < 12; bit_index = bit_index + 1)
            check_capture(12'h001 << bit_index, bit_index[0]);

        check_capture(12'hA53, 0);
        check_capture(12'hA53, 1);  // Same data, only the flag changes.
        check_capture(12'hFFF, 1);
        check_capture(12'h000, 0);

        $display("PASS: ADC bit order, rising-edge capture, and overrange alignment");
        $finish;
    end
endmodule
