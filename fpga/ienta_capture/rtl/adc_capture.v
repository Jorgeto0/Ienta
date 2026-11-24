module adc_capture (
    input  wire        clk,
    input  wire        adc_d0, adc_d1, adc_d2, adc_d3,
    input  wire        adc_d4, adc_d5, adc_d6, adc_d7,
    input  wire        adc_d8, adc_d9, adc_d10, adc_d11,
    input  wire        adc_ovr,
    output reg  [11:0] sample,
    output reg         sample_ovr
);
    always @(posedge clk) begin
        sample <= {adc_d11, adc_d10, adc_d9, adc_d8,
                   adc_d7,  adc_d6,  adc_d5, adc_d4,
                   adc_d3,  adc_d2,  adc_d1, adc_d0};
        sample_ovr <= adc_ovr;
    end
endmodule
