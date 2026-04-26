//------------------------------------------------------------------
//-- TinoRV Testbench — Focused CPU verification
//-- Tests ROM program execution and I/O writes
//------------------------------------------------------------------

`timescale 1ns/1ps

module tinorv_counter_tb;

    reg clk = 0;
    reg reset_n = 0;

    // Fast clock for simulation (100ns period)
    always #50 clk = ~clk;

    wire LED0, LED1, LED2, LED3;
    wire seg_a, seg_b, seg_c, seg_d, seg_e, seg_f, seg_g, sel;
    wire led0, led1, led2, led3, led4, led5, led6, led7;

    top dut (
        .clk(clk),
        .reset_n(reset_n),
        .LED0(LED0), .LED1(LED1), .LED2(LED2), .LED3(LED3),
        .seg_a(seg_a), .seg_b(seg_b), .seg_c(seg_c),
        .seg_d(seg_d), .seg_e(seg_e), .seg_f(seg_f),
        .seg_g(seg_g), .sel(sel),
        .led0(led0), .led1(led1), .led2(led2), .led3(led3),
        .led4(led4), .led5(led5), .led6(led6), .led7(led7)
    );

    // Track 7-segment value changes
    reg [7:0] last_seg = 8'hFF;
    integer seg_changes = 0;
    integer max_seg_val = 0;

    always @(posedge clk) begin
        if (reset_n && dut.io_seg != last_seg) begin
            seg_changes = seg_changes + 1;
            $display("[%0t] 7-SEG value changed: %0d (was %0d)", $time, dut.io_seg, last_seg);
            if (dut.io_seg > max_seg_val && dut.io_seg < 100)
                max_seg_val = dut.io_seg;
            last_seg <= dut.io_seg;
        end
    end

    initial begin
        $dumpfile("build/tinorv_counter.vcd");
        $dumpvars(0, tinorv_counter_tb);

        // Reset
        reset_n = 0;
        #1000;
        reset_n = 1;
        $display("[%0t] Reset released, CPU running", $time);

        // Run for enough time to see counter activity
        #2000000;  // 2ms

        $display("[%0t] === Test Complete ===", $time);
        $display("[%0t] 7-segment changes: %0d", $time, seg_changes);
        $display("[%0t] Max 7-segment value: %0d", $time, max_seg_val);
        $display("[%0t] Final 7-segment value: %0d", $time, dut.io_seg);
        $display("[%0t] Final LEDs: 0x%08h", $time, dut.io_leds);

        if (seg_changes > 0)
            $display("PASS: Counter is running (7-seg changes detected)");
        else
            $display("FAIL: No 7-segment changes detected — CPU may not be running");

        $finish;
    end

endmodule