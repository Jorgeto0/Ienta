module adc_ring_buffer #(
    parameter ADDR_WIDTH = 14
) (
    input  wire                  clk,
    input  wire                  reset,
    input  wire                  write_enable,
    input  wire [11:0]           sample,
    input  wire                  sample_ovr,

    input  wire                  read_enable,
    input  wire [ADDR_WIDTH-1:0] read_addr,
    output reg  [15:0]           read_word,

    output reg  [ADDR_WIDTH-1:0] next_write_addr,
    output reg                   full
);
    localparam DEPTH = 1 << ADDR_WIDTH;
    reg [15:0] memory [0:DEPTH-1];

    always @(posedge clk) begin
        if (reset) begin
            next_write_addr <= 0;
            full <= 1'b0;
        end else if (write_enable) begin
            memory[next_write_addr] <= {3'b000, sample_ovr, sample};
            next_write_addr <= next_write_addr + 1'b1;

            if (next_write_addr == DEPTH - 1)
                full <= 1'b1;
        end
    end

    always @(posedge clk) begin
        if (read_enable)
            read_word <= memory[read_addr];
    end
endmodule
