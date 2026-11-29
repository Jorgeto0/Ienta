module clip_spi (
    input  wire clk,
    input  wire reset,
    input  wire spi_cs_n,
    input  wire spi_sclk,
    input  wire spi_mosi,
    output wire spi_miso,
    output wire spi_miso_oe,
    input  wire ready_a,
    input  wire ready_b
);
    reg [1:0] cs_sync;
    reg [1:0] sclk_sync;
    reg [1:0] mosi_sync;
    reg sclk_previous;

    always @(posedge clk) begin
        if (reset) begin
            cs_sync       <= 2'b11;
            sclk_sync     <= 2'b00;
            mosi_sync     <= 2'b00;
            sclk_previous <= 1'b0;
        end else begin
            cs_sync       <= {cs_sync[0], spi_cs_n};
            sclk_sync     <= {sclk_sync[0], spi_sclk};
            mosi_sync     <= {mosi_sync[0], spi_mosi};
            sclk_previous <= sclk_sync[1];
        end
    end

    wire rising_sclk  =  sclk_sync[1] && !sclk_previous;
    wire falling_sclk = !sclk_sync[1] &&  sclk_previous;

    reg [3:0] command_bits;
    reg [7:0] command_shift;
    reg [7:0] response_shift;
    reg miso_bit;

    // The eventual I/O wrapper uses oe to release MISO when CS_n rises.
    assign spi_miso_oe = !spi_cs_n && !reset;
    assign spi_miso = miso_bit;

    always @(posedge clk) begin
        if (reset || cs_sync[1]) begin
            command_bits   <= 0;
            command_shift  <= 0;
            response_shift <= 0;
            miso_bit       <= 0;
        end else if (rising_sclk && command_bits < 8) begin
            command_shift <= {command_shift[6:0], mosi_sync[1]};
            command_bits <= command_bits + 1'b1;
            if (command_bits == 7) begin
                if ({command_shift[6:0], mosi_sync[1]} == 8'h01)
                    response_shift <= {6'b0, ready_b, ready_a};
            end
        end else if (falling_sclk && command_bits == 8) begin
            miso_bit <= response_shift[7];
            response_shift <= {response_shift[6:0], 1'b0};
        end
    end
endmodule
