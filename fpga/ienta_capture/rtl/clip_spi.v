module clip_spi (
    input  wire clk,
    input  wire reset,
    input  wire spi_cs_n,
    input  wire spi_sclk,
    input  wire spi_mosi,
    output wire spi_miso,
    output wire spi_miso_oe,
    input  wire ready_a,
    input  wire ready_b,
    output reg  read_request,
    output reg  read_bank,
    output reg  [13:0] read_index,
    input  wire [15:0] read_word,
    output reg  release_a_pulse,
    output reg  release_b_pulse,
    output reg  trigger_pulse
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

    localparam OPCODE     = 3'd0,
               BANK       = 3'd1,
               INDEX_HIGH = 3'd2,
               INDEX_LOW  = 3'd3,
               SEND_HIGH  = 3'd4,
               SEND_LOW   = 3'd5,
               DONE       = 3'd6,
               RELEASE_BANK = 3'd7;

    reg [2:0] state;
    reg [2:0] bit_count;
    reg [7:0] rx_shift;
    reg [7:0] index_high;
    reg [15:0] tx_shift;
    reg fetch_pending;
    reg miso_bit;

    wire [7:0] received_byte = {rx_shift[6:0], mosi_sync[1]};
    wire selected_ready = read_bank ? ready_b : ready_a;

    assign spi_miso_oe = !spi_cs_n && !reset;
    assign spi_miso = miso_bit;

    always @(posedge clk) begin
        if (reset || cs_sync[1]) begin
            state         <= OPCODE;
            bit_count     <= 0;
            rx_shift      <= 0;
            index_high    <= 0;
            tx_shift      <= 0;
            read_request  <= 0;
            release_a_pulse <= 1'b0;
            release_b_pulse <= 1'b0;
            trigger_pulse <= 1'b0;
            fetch_pending <= 0;
            read_bank     <= 0;
            read_index    <= 0;
            miso_bit      <= 0;
        end else begin
            // The ring samples read_request on the next capture clock.
            // Its registered word is available on the clock after that.
            read_request  <= 1'b0;
            release_a_pulse <= 1'b0;
            release_b_pulse <= 1'b0;
            trigger_pulse <= 1'b0;
            fetch_pending <= read_request;
            if (fetch_pending)
                tx_shift <= read_word;

            if (falling_sclk) begin
                miso_bit <= tx_shift[15];
                tx_shift <= {tx_shift[14:0], 1'b0};
            end

            if (rising_sclk) begin
                rx_shift <= received_byte;
                bit_count <= bit_count + 1'b1;
                if (bit_count == 7) begin
                    case (state)
                        OPCODE: begin
                            case (received_byte)
                                8'h01: begin
                                    tx_shift <= {6'b0, ready_b, ready_a, 8'b0};
                                    state <= DONE;
                                end
                                8'h02: state <= BANK;
                                8'h03: state <= RELEASE_BANK;
                                8'h04: begin
                                    trigger_pulse <= 1'b1;
                                    state <= DONE;
                                end
                                default: state <= DONE;
                            endcase
                        end
                        BANK: begin
                            if (received_byte <= 1) begin
                                read_bank <= received_byte[0];
                                state <= INDEX_HIGH;
                            end else begin
                                state <= DONE;
                            end
                        end
                        RELEASE_BANK: begin
                            // This branch runs only after all eight bank bits arrive.
                            release_a_pulse <= (received_byte == 8'h00) && ready_a;
                            release_b_pulse <= (received_byte == 8'h01) && ready_b;
                            state <= DONE;
                        end
                        INDEX_HIGH: begin
                            index_high <= received_byte;
                            state <= INDEX_LOW;
                        end
                        INDEX_LOW: begin
                            if (selected_ready && index_high[7:6] == 0) begin
                                read_index <= {index_high[5:0], received_byte};
                                read_request <= 1'b1;
                                state <= SEND_HIGH;
                            end else begin
                                state <= DONE;
                            end
                        end
                        SEND_HIGH: state <= SEND_LOW;
                        SEND_LOW: begin
                            if (read_index == 14'h3fff || !selected_ready) begin
                                state <= DONE;
                            end else begin
                                read_index <= read_index + 1'b1;
                                read_request <= 1'b1;
                                state <= SEND_HIGH;
                            end
                        end
                        default: state <= DONE;
                    endcase
                end
            end
        end
    end
endmodule
