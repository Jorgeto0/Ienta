module ienta_capture (
    input  wire       clk,
    input  wire       reset,
    output reg  [7:0] count,
    input  wire       adc_d0, adc_d1, adc_d2, adc_d3,
    input  wire       adc_d4, adc_d5, adc_d6, adc_d7,
    input  wire       adc_d8, adc_d9, adc_d10, adc_d11,
    input  wire       adc_ovr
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

    always @(posedge clk) begin
        if (reset)
            count <= 8'd0;
        else
            count <= count + 8'd1;
    end
endmodule
