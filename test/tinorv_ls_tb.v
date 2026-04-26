//------------------------------------------------------------------
//-- Load/Store testbench — instant-ready memory
//------------------------------------------------------------------

`timescale 1ns / 1ps

module testbench;

    reg clk = 0;
    reg reset = 1;
    reg [31:0] irq = 0;

    wire        mem_valid;
    wire        mem_instr;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [ 3:0] mem_wstrb;
    wire        mem_ready;
    wire [31:0] mem_rdata;

    // Memory array
    reg [31:0] mem [0:16383];
    integer i;

    initial begin
        for (i = 0; i < 16384; i = i + 1)
            mem[i] = 32'h00000013;

        // Test program
        mem[0] = 32'h00500093;  // ADDI x1, x0, 5       ; x1 = 5
        mem[1] = 32'h00300113;  // ADDI x2, x0, 3       ; x2 = 3
        mem[2] = 32'h002081B3;  // ADD  x3, x1, x2      ; x3 = 8
        mem[3] = 32'h00400193;  // ADDI x3, x0, 4       ; x3 = 4 (override)
        // Use addr 0x800 (in our flat memory space) for data
        mem[4] = 32'h00020117;  // addi x2, x0, 0x800   -- NO, ADDI only 12 bits
        // Use LUI to set high address
        // LUI x4, 0x10 → x4 = 0x10000 — too high for 16-bit index
        // Let's use a simpler approach: store to offset from x0
        // With flat memory, store to address 0x100 (which is word 64)
        // ADDI x4, x0, 0x100
        mem[4] = 32'h10004213;  // ADDI x4, x0, 256     ; x4 = 256 (0x100)
        mem[5] = 32'h00322023;  // SW   x3, 0(x4)       ; mem[0x100] = 4
        mem[6] = 32'h00022283;  // LW   x5, 0(x4)       ; x5 = mem[0x100] = 4
        mem[7] = 32'h00422203;  // LW   x4, 4(x4)       ; x4 = ? (undefined, should be 0)
        // Verify: x5 should be 4
        mem[8] = 32'h00100073;  // EBREAK
    end

    // Instant-ready memory (combinational read, synchronous write)
    assign mem_ready = mem_valid;  // Always ready
    assign mem_rdata = mem[mem_addr[15:2]];

    always @(posedge clk) begin
        if (mem_valid && mem_wstrb != 4'b0000) begin
            case (mem_wstrb)
                4'b0001: mem[mem_addr[15:2]][ 7: 0] <= mem_wdata[ 7: 0];
                4'b0011: mem[mem_addr[15:2]][15: 0] <= mem_wdata[15: 0];
                4'b1111: mem[mem_addr[15:2]] <= mem_wdata;
                default: ;
            endcase
        end
    end

    tinorv uut (
        .clk(clk), .reset(reset),
        .mem_valid(mem_valid), .mem_instr(mem_instr),
        .mem_ready(mem_ready), .mem_addr(mem_addr),
        .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb),
        .mem_rdata(mem_rdata), .irq(irq)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/tinorv_test.vcd");
        $dumpvars(0, testbench);

        reset = 1; #100; reset = 0;
        #2000;

        $display("--- LS Results ---");
        $display("x1 = %0d (expect 5)", uut.regfile[1]);
        $display("x3 = %0d (expect 4)", uut.regfile[3]);
        $display("x5 = %0d (expect 4, LW)", uut.regfile[5]);

        if (uut.regfile[5] == 4)
            $display("PASS: LW works!");
        else
            $display("FAIL: LW got %0d, expected 4", uut.regfile[5]);

        $finish;
    end

endmodule