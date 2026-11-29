`timescale 1ns/1fs

module tb_ienta_capture;
    reg clk = 0;
    reg reset = 1;
    wire [7:0] count;
    integer step;

    ienta_capture dut (
        .release_a(1'b0), .release_b(1'b0),.clk(clk), .reset(reset), .count(count));

    // Two half-periods make one 15.625 ns clock cycle (64 MHz).
    always #7.8125 clk = ~clk;

    // The counter updates on the rising edge. Read it on the falling edge.
    task check_count(input [7:0] expected);
        @(negedge clk);
        if (count !== expected)
            $fatal(1, "Expected %0d, got %0d", expected, count);
    endtask

    initial begin
        check_count(0);          // First rising edge with reset active.
        reset = 0;

        for (step = 1; step <= 257; step = step + 1)
            check_count(step % 256);  // Includes 254, 255, 0, 1.

        reset = 1;               // Reset again while count is 1.
        check_count(0);
        check_count(0);          // Stays at zero while reset is held.
        reset = 0;
        check_count(1);          // Counting resumes.

        $display("PASS: reset, counting, wraparound, and restart");
        $finish;
    end
endmodule
