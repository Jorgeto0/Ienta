`timescale 1ns/1fs

module tb_adc_ring_buffer;
    localparam ADDR_WIDTH = 14;
    localparam DEPTH = 1 << ADDR_WIDTH;
    localparam EXTRA = 37;
    localparam TOTAL = DEPTH + EXTRA;

    reg clk = 0;
    reg reset = 1;
    reg write_enable = 0;
    reg [11:0] sample = 0;
    reg sample_ovr = 0;
    reg read_enable = 0;
    reg [ADDR_WIDTH-1:0] read_addr = 0;

    wire [15:0] read_word;
    wire [ADDR_WIDTH-1:0] next_write_addr;
    wire full;

    // Keep the input history in chronological order, independent of RAM addresses.
    reg [15:0] history [0:TOTAL-1];
    reg [15:0] pattern = 16'hACE1;
    integer i;

    always #7.8125 clk = ~clk;

    adc_ring_buffer #(.ADDR_WIDTH(ADDR_WIDTH)) dut (
        .clk(clk),
        .reset(reset),
        .write_enable(write_enable),
        .sample(sample),
        .sample_ovr(sample_ovr),
        .read_enable(read_enable),
        .read_addr(read_addr),
        .read_word(read_word),
        .next_write_addr(next_write_addr),
        .full(full)
    );

    initial begin
        @(posedge clk);
        #1;
        if (next_write_addr !== 0 || full !== 1'b0)
            $fatal(1, "Reset failed: addr=%0d full=%b", next_write_addr, full);

        for (i = 0; i < TOTAL; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            write_enable = 1;
            sample = pattern[11:0];
            sample_ovr = pattern[15];
            history[i] = {3'b000, sample_ovr, sample};
            pattern = {pattern[14:0],
                       pattern[15] ^ pattern[13] ^ pattern[12] ^ pattern[10]};

            @(posedge clk);
            #1;
            if (next_write_addr !== ((i + 1) % DEPTH))
                $fatal(1, "Write %0d: next address is %0d", i + 1, next_write_addr);
            if (full !== (i + 1 >= DEPTH))
                $fatal(1, "Write %0d: full is %b", i + 1, full);
        end

        // Freeze writes. Read from the oldest retained sample through the newest.
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(negedge clk);
            write_enable = 0;
            read_enable = 1;
            read_addr = (EXTRA + i) % DEPTH;

            @(posedge clk);
            #1;
            if (next_write_addr !== EXTRA || full !== 1'b1)
                $fatal(1, "Buffer state changed while writes were paused");
            if (read_word !== history[EXTRA + i])
                $fatal(1, "Address %0d: expected %04h, got %04h",
                       read_addr, history[EXTRA + i], read_word);
        end

        $display("PASS: 16384-word ring, full flag, wraparound, and ordered ADC/overrange readback");
        $finish;
    end
endmodule
