`timescale 1ns/1fs

module tb_ienta_adc_wiring;
    reg         clk = 0;
    reg  [11:0] adc_data = 0;
    reg         adc_ovr = 0;

    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .release_a(1'b0), .release_b(1'b0),
        .clk     (clk),
        .reset   (1'b0),
        .count   (),
        .adc_d0  (adc_data[0]),
        .adc_d1  (adc_data[1]),
        .adc_d2  (adc_data[2]),
        .adc_d3  (adc_data[3]),
        .adc_d4  (adc_data[4]),
        .adc_d5  (adc_data[5]),
        .adc_d6  (adc_data[6]),
        .adc_d7  (adc_data[7]),
        .adc_d8  (adc_data[8]),
        .adc_d9  (adc_data[9]),
        .adc_d10 (adc_data[10]),
        .adc_d11 (adc_data[11]),
        .adc_ovr (adc_ovr)
    );

    task automatic check_sample(input [11:0] data, input overrange);
        reg [12:0] previous;
        @(negedge clk);
        previous = {dut.sample_ovr, dut.sample};
        adc_data = data;
        adc_ovr = overrange;

        #1;
        if ({dut.sample_ovr, dut.sample} !== previous)
            $fatal(1, "Captured value changed before the rising edge");

        @(posedge clk);
        #1;
        if ({dut.sample_ovr, dut.sample} !== {overrange, data})
            $fatal(1, "Expected data=%03h ovr=%b, got data=%03h ovr=%b",
                   data, overrange, dut.sample, dut.sample_ovr);
    endtask

    integer bit_index;
    initial begin
        for (bit_index = 0; bit_index < 12; bit_index = bit_index + 1)
            check_sample(12'h001 << bit_index, 1'b0);

        check_sample(12'hA53, 1'b0);
        check_sample(12'hA53, 1'b1);
        check_sample(12'hA53, 1'b0);
        check_sample(12'hFFF, 1'b1);
        check_sample(12'h000, 1'b0);

        $display("PASS: top-level ADC bit order, rising-edge capture, and overrange alignment");
        $finish;
    end
endmodule
