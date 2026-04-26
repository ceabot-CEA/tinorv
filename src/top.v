//------------------------------------------------------------------
//-- TinoRV SoC — Top Level for EDU-CIAA-FPGA
//-- iCE40-HX4K, 12 MHz clock
//-- 
//-- Peripherals:
//--   - 4 onboard LEDs (active low)
//--   - 8 PMOD-LEDx8 on J5
//--   - PMOD-DTx2 7-segment display on J6
//--   - UART TX (placeholder, pin assigned but not implemented)
//------------------------------------------------------------------

module top (
    input        clk,        // 12 MHz (pin 94)
    input        reset_n,    // Active-low reset (pin 37)

    // Onboard LEDs (active low)
    output       LED0,
    output       LED1,
    output       LED2,
    output       LED3,

    // PMOD-DTx2 on J6 (7-segment display)
    output       seg_a,      // Pin 18
    output       seg_b,      // Pin 22
    output       seg_c,      // Pin 21
    output       seg_d,      // Pin 19
    output       seg_e,      // Pin 23
    output       seg_f,      // Pin 24
    output       seg_g,      // Pin 20
    output       sel,        // Digit select, Pin 17

    // PMOD-LEDx8 on J5
    output       led0,       // Pin 16
    output       led1,       // Pin 15
    output       led2,       // Pin 12
    output       led3,       // Pin 11
    output       led4,       // Pin 10
    output       led5,       // Pin 9
    output       led6,       // Pin 8
    output       led7        // Pin 7
);

    wire reset = ~reset_n;

    // CPU bus
    wire        mem_valid;
    wire        mem_instr;
    wire        mem_ready;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [ 3:0] mem_wstrb;
    wire [31:0] mem_rdata;

    // I/O
    wire [31:0] io_leds;
    wire [ 7:0] io_seg;
    wire        io_sel;

    // CPU
    tinorv #(.RESET_ADDR(32'h00000000)) cpu (
        .clk(clk), .reset(reset),
        .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(32'b0)
    );

    // Memory + I/O
    memory #(.RESET_ADDR(32'h00000000)) mem (
        .clk(clk), .reset(reset),
        .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata),
        .io_leds(io_leds), .io_seg(io_seg), .io_sel(io_sel),
        .io_uart_tx(), .io_uart_rx(1'b1)
    );

    // 7-Segment Display (PMOD-DTx2 on J6)
    wire [6:0] seg_out;
    wire       sel_out;
    display7seg dtx2 (
        .clk(clk), .reset(reset),
        .seg_val(io_seg), .seg_update(1'b1),
        .seg_out(seg_out), .sel_out(sel_out)
    );

    // Map display segments to pins
    assign seg_a = seg_out[0];
    assign seg_b = seg_out[1];
    assign seg_c = seg_out[2];
    assign seg_d = seg_out[3];
    assign seg_e = seg_out[4];
    assign seg_f = seg_out[5];
    assign seg_g = seg_out[6];
    assign sel   = sel_out;

    // Onboard LEDs (active low, show low 4 bits)
    assign LED0 = ~io_leds[0];
    assign LED1 = ~io_leds[1];
    assign LED2 = ~io_leds[2];
    assign LED3 = ~io_leds[3];

    // PMOD-LEDx8 on J5 (show bits 4-11)
    assign led0 = ~io_leds[4];
    assign led1 = ~io_leds[5];
    assign led2 = ~io_leds[6];
    assign led3 = ~io_leds[7];
    assign led4 = ~io_leds[8];
    assign led5 = ~io_leds[9];
    assign led6 = ~io_leds[10];
    assign led7 = ~io_leds[11];

endmodule