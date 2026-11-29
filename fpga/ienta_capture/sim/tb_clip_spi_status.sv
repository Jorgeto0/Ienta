`timescale 1ns/1ps

module tb_clip_spi_status;
    reg clk = 0, reset = 1;
    reg cs_n = 1, sclk = 0, mosi = 0;
    reg ready_a = 0, ready_b = 0;
    wire miso, miso_oe;

    always #7.8125 clk = ~clk;

    clip_spi dut (
        .clk(clk), .reset(reset),
        .spi_cs_n(cs_n), .spi_sclk(sclk), .spi_mosi(mosi),
        .spi_miso(miso), .spi_miso_oe(miso_oe),
        .ready_a(ready_a), .ready_b(ready_b)
    );

    task automatic transfer_byte(input [7:0] tx, output [7:0] rx);
        integer bit_number;
        for (bit_number = 7; bit_number >= 0; bit_number = bit_number - 1) begin
            mosi = tx[bit_number];
            #125;
            sclk = 1;
            rx[bit_number] = miso;
            #125;
            sclk = 0;
        end
    endtask

    task automatic select_device;
        cs_n = 0;
        #80;
        if (miso_oe !== 1'b1) $fatal(1, "MISO disabled during selection");
    endtask

    task automatic deselect_device;
        cs_n = 1;
        #1;
        if (miso_oe !== 1'b0) $fatal(1, "MISO still enabled after CS_n rose");
        #100;
    endtask

    reg [7:0] received;
    integer state;
    initial begin
        repeat (4) @(negedge clk);
        reset = 0;
        #71;

        for (state = 0; state < 4; state = state + 1) begin
            {ready_b, ready_a} = state[1:0];
            select_device();
            transfer_byte(8'h01, received);

            // Change the flags after the opcode. The response must retain
            // the snapshot taken when the opcode was received.
            {ready_b, ready_a} = ~state[1:0];
            transfer_byte(8'h00, received);
            if (received !== state[7:0])
                $fatal(1, "STATUS expected %02h, received %02h", state, received);
            deselect_device();
            #13;
        end

        // End a command after three bits. The next selection must start fresh.
        select_device();
        repeat (3) begin
            mosi = 1;
            #125; sclk = 1;
            #125; sclk = 0;
        end
        deselect_device();

        {ready_b, ready_a} = 2'b10;
        select_device();
        transfer_byte(8'h01, received);
        transfer_byte(8'h00, received);
        if (received !== 8'h02) $fatal(1, "STATUS failed after aborted command");
        deselect_device();

        $display("PASS: SPI STATUS, all four bank states, stable snapshot, aborted command recovery, and MISO enable");
        $finish;
    end
endmodule
