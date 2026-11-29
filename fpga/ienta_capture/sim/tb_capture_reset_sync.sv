`timescale 1ns/1ps

module tb_capture_reset_sync;
    reg clk = 0;
    reg capture_reset_n = 1;
    wire reset;

    capture_reset_sync dut (
        .clk(clk),
        .capture_reset_n(capture_reset_n),
        .reset(reset)
    );

    // A synchronous consumer makes the first usable capture edge observable.
    reg [3:0] sample_count;
    always @(posedge clk) begin
        if (reset)
            sample_count <= 0;
        else
            sample_count <= sample_count + 1'b1;
    end

    task automatic clock_edge;
        #5; clk = 1;
        #5; clk = 0;
    endtask

    task automatic check_restart;
        #3; capture_reset_n = 1;
        #20;
        if (reset !== 1'b1)
            $fatal(1, "Reset released while ADC clock was stopped");

        clock_edge();
        if (reset !== 1'b1 || sample_count !== 0)
            $fatal(1, "First edge must keep capture in reset");

        clock_edge();
        if (reset !== 1'b0 || sample_count !== 0)
            $fatal(1, "Second edge must release reset after clearing capture");

        clock_edge();
        if (reset !== 1'b0 || sample_count !== 1)
            $fatal(1, "Capture must start on the third edge");
    endtask

    initial begin
        #2; capture_reset_n = 0;
        #1;
        if (reset !== 1'b1)
            $fatal(1, "Startup reset did not assert with the clock stopped");
        check_restart();

        // Assert again after capture has started, with no intervening edge.
        #2; capture_reset_n = 0;
        #1;
        if (reset !== 1'b1 || sample_count !== 1)
            $fatal(1, "Reset assertion or synchronous consumer behavior incorrect");
        check_restart();

        $display("PASS: reset asserts with ADC clock stopped, releases after two rising edges, and capture restarts on the third");
        $finish;
    end
endmodule
