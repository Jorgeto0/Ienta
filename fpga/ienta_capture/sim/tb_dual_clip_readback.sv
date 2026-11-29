`timescale 1ns/1ps

module tb_dual_clip_readback;
    localparam DEPTH = 16384;
    localparam HALF = DEPTH / 2;
    localparam TRIGGER_A = DEPTH - 1;
    localparam TRIGGER_B = TRIGGER_A + HALF;

    reg clk = 0, reset = 1, trigger_in = 0;
    reg [11:0] adc = 0;
    reg ovr = 0;
    reg read_enable = 0, bank = 0;
    reg release_a = 0, release_b = 0;
    integer first_a = TRIGGER_A - HALF;
    integer first_b = TRIGGER_B - HALF;
    reg [13:0] index = 0;
    wire ready_a, ready_b;
    wire [15:0] word_out;

    always #7.8125 clk = ~clk;

    ienta_capture dut (
        .release_a(release_a), .release_b(release_b),
        .clk(clk), .reset(reset), .count(),
        .adc_d0(adc[0]), .adc_d1(adc[1]), .adc_d2(adc[2]), .adc_d3(adc[3]),
        .adc_d4(adc[4]), .adc_d5(adc[5]), .adc_d6(adc[6]), .adc_d7(adc[7]),
        .adc_d8(adc[8]), .adc_d9(adc[9]), .adc_d10(adc[10]), .adc_d11(adc[11]),
        .adc_ovr(ovr), .trigger_in(trigger_in),
        .clip_ready(ready_a), .clip_ready_b(ready_b), .clip_start_addr(),
        .ring_read_enable(read_enable), .ring_read_bank(bank),
        .ring_read_addr(index), .ring_read_word(word_out)
    );

    function automatic [15:0] input_word(input integer n);
        reg [11:0] data;
        reg overrange;
        data = n ^ (n >> 5);
        overrange = (n % 13 == 0);
        input_word = {3'b000, overrange, data};
    endfunction

    task automatic check_read(input bit selected_bank, input integer clip_index);
        integer first_sample;
        reg [15:0] expected;
        first_sample = selected_bank ? first_b : first_a;
        expected = input_word(first_sample + clip_index);
        @(negedge clk);
        read_enable = 1;
        bank = selected_bank;
        index = clip_index[13:0];
        @(posedge clk);
        #1;
        if (word_out !== expected)
            $fatal(1, "Bank %0d index %0d: expected %04h, got %04h",
                   selected_bank, clip_index, expected, word_out);
    endtask

    // Both banks enter frozen. Release one, then verify both complete clips.
    task automatic recapture(input bit selected_bank, input integer base);
        integer n;
        integer trigger_at;
        reg [15:0] incoming;
        trigger_at = HALF + 7;

        for (n = 0; n <= trigger_at + HALF + 2; n = n + 1) begin
            @(negedge clk);
            read_enable = 0;
            release_a = !selected_bank && (n == 0 || n == 5);
            release_b =  selected_bank && (n == 0 || n == 5);
            incoming = input_word(base + n);
            adc = incoming[11:0];
            ovr = incoming[12];
            // The early trigger arrives before fresh pre-trigger history is full.
            trigger_in = (n == 3 || n == trigger_at);
            @(posedge clk);
            #1;
            if ((selected_bank ? ready_a : ready_b) !== 1'b1)
                $fatal(1, "Releasing bank %0d disturbed the other ready flag", selected_bank);
            if ((selected_bank ? ready_b : ready_a) !== (n >= trigger_at + HALF))
                $fatal(1, "Bank %0d froze on the wrong sample %0d", selected_bank, n);
        end

        if (selected_bank)
            first_b = base + trigger_at - HALF;
        else
            first_a = base + trigger_at - HALF;

        for (n = 0; n < DEPTH; n = n + 1) begin
            check_read(0, n);
            check_read(1, n);
        end
    endtask

    integer i;
    reg [15:0] stimulus, held_word;
    task automatic check_release_while_other_bank_is_armed;
        integer n;
        integer second_trigger;
        reg [15:0] incoming;
        begin
            second_trigger = TRIGGER_B + 5;
            @(negedge clk);
            reset = 1;
            release_a = 0;
            release_b = 0;
            trigger_in = 0;
            read_enable = 0;
            repeat (2) @(posedge clk);

            for (n = 0; n <= second_trigger + HALF; n = n + 1) begin
                @(negedge clk);
                reset = 0;
                incoming = input_word(n);
                adc = incoming[11:0];
                ovr = incoming[12];
                release_a = (n == TRIGGER_B + 2);
                trigger_in = (n == TRIGGER_A || n == second_trigger);
                @(posedge clk);
                #1;
                if (ready_a !== (n >= TRIGGER_B && n < TRIGGER_B + 2))
                    $fatal(1, "Unexpected A ready flag at sample %0d", n);
                if (ready_b !== (n == second_trigger + HALF))
                    $fatal(1, "Unexpected B ready flag at sample %0d", n);
            end

            first_b = second_trigger - HALF;
            for (n = 0; n < DEPTH; n = n + 1)
                check_read(1, n);
            $display("PASS: early release of A preserved B trigger and all 16384 B words");
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        for (i = 0; i <= TRIGGER_B + HALF + 4; i = i + 1) begin
            @(negedge clk);
            reset = 0;
            stimulus = input_word(i);
            adc = stimulus[11:0];
            ovr = stimulus[12];
            trigger_in = (i == TRIGGER_A || i == TRIGGER_B);
            @(posedge clk);
            #1;
            // Each ADC input reaches the ring one rising edge after pin capture.
            if (ready_a !== (i >= TRIGGER_A + HALF) ||
                ready_b !== (i >= TRIGGER_B + HALF))
                $fatal(1, "Unexpected ready flags at ADC input sample %0d", i);
        end

        for (i = 0; i < DEPTH; i = i + 1) begin
            check_read(0, i);
            check_read(1, i);
        end

        held_word = word_out;
        @(negedge clk);
        read_enable = 0;
        bank = 0;
        index = 0;
        #1;
        if (word_out !== held_word)
            $fatal(1, "Changing the bank selector changed the last read word");
        @(posedge clk);
        #1;
        if (word_out !== held_word)
            $fatal(1, "A disabled read changed the last read word");

        check_read(0, 0);
        $display("PASS: both freeze edges, 32768 alternating bank reads, disabled-read hold, and read restart");
        recapture(0, 50003);
        recapture(1, 90007);
        $display("PASS: independent release and recapture in both directions; every retained word verified");
        check_release_while_other_bank_is_armed();
        $finish;
    end
endmodule
