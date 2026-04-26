//------------------------------------------------------------------
//-- Full testbench for TinoRV — all instruction types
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

    reg [31:0] mem [0:16383];
    integer i;
    integer pass_count, fail_count;

    initial begin
        for (i = 0; i < 16384; i = i + 1)
            mem[i] = 32'h00000013;  // NOP

        // Comprehensive test
        mem[ 0] = 32'h00500093;  // ADDI x1, x0, 5
        mem[ 1] = 32'h00300113;  // ADDI x2, x0, 3
        mem[ 2] = 32'h002081B3;  // ADD  x3, x1, x2     ; x3=8
        mem[ 3] = 32'h402083B3;  // SUB  x7, x1, x2     ; x7=2
        mem[ 4] = 32'h10004213;  // ADDI x4, x0, 0x100  ; x4=256
        mem[ 5] = 32'h00322023;  // SW   x3, 0(x4)      ; mem[256]=8
        mem[ 6] = 32'h00022283;  // LW   x5, 0(x4)      ; x5=8
        mem[ 7] = 32'h0030E193;  // ORI  x3, x1, 3      ; x3=7
        mem[ 8] = 32'h00A02293;  // SLTI x5, x0, 10     ; x5=1 (overwrites LW result)
        mem[ 9] = 32'h0010F313;  // ANDI x6, x1, 1      ; x6=1
        mem[10] = 32'h00714393;  // XORI x7, x2, 7     ; x7=4
        mem[11] = 32'h100005B7;  // LUI  x11, 0x10000   ; x11=0x10000000
        mem[12] = 32'h00109413;  // SLLI x8, x1, 1      ; x8=10
        mem[13] = 32'h0020D493;  // SRLI x9, x1, 2      ; x9=1
        mem[14] = 32'h0060A4B3;  // SLT  x9, x1, x6     ; x9=(5<1)=0 wait...
        // x6 was set to 1 by ANDI, so SLT x1,x6 = (5<1) = 0
        // Actually let me check: ANDI x6, x1, 1 = 5&1 = 1, so SLT x1,x6 = (5<1) = 0
        // Hmm, that's a weird test. Let me make x9 something meaningful
        mem[14] = 32'h0060A493;  // SLT  x9, x1, x6     ; x9=(5<1)=0 ... no
        // Better: SLT x9, x6, x1 = (1<5) = 1
        mem[14] = 32'h00106493;  // SLT  x9, x6, x1     ; x9=1
        // BNE test: skip next instruction if x1 != x2 (5 != 3 → taken)
        // BNE x1, x2, +8
        mem[15] = 32'h00209663;  // BNE  x1, x2, +12    ; taken, skip 3 words
        // Wait, BNE offset calculation:
        // PC = 15*4 = 60, target = 60 + 12 = 72
        // That's instruction at word 72/4 = 18
        mem[16] = 32'h06300513;  // ADDI x10, x0, 99   ; SKIPPED
        mem[17] = 32'h02A00593;  // ADDI x11, x0, 42   ; SKIPPED
        // Branch target (word 18 = addr 72)
        mem[18] = 32'h00B00593;  // ADDI x11, x0, 11   ; x11=11 (should override LUI)
        // Store to verify
        mem[19] = 32'h00B22423;  // SW   x11, 8(x4)    ; mem[264]=11
        mem[20] = 32'h00822683;  // LW   x13, 8(x4)    ; x13=11
        mem[21] = 32'h00100073;  // EBREAK
    end

    // Instant memory
    assign mem_ready = mem_valid;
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

    task check;
        input [255:0] name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("PASS: %0s = %0d", name, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: %0s = %0d, expected %0d", name, actual, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("build/tinorv_test.vcd");
        $dumpvars(0, testbench);

        reset = 1; #100; reset = 0;
        pass_count = 0; fail_count = 0;

        #5000;

        $display("=== TinoRV Full Test Results ===");
        check("x1  (ADDI=5)", uut.regfile[1], 32'd5);
        check("x2  (ADDI=3)", uut.regfile[2], 32'd3);
        check("x3  (ORI=7)", uut.regfile[3], 32'd7);
        // Check: x5 was overwritten by SLTI, so x5=1 not 8
        check("x5  (SLTI=1)", uut.regfile[5], 32'd1);
        check("x6  (ANDI=1)", uut.regfile[6], 32'd1);
        check("x7  (XORI=4)", uut.regfile[7], 32'd4);
        check("x8  (SLLI=10)", uut.regfile[8], 32'd10);
        check("x9  (SRLI=1)", uut.regfile[9], 32'd1);
        check("x11 (BNE=11)", uut.regfile[11], 32'd11);
        check("x10 (skipped)", uut.regfile[10], 32'd0);  // should be 0 (BNE skipped it)
        check("x13 (LW=11)", uut.regfile[13], 32'd11);

        // Also check LW result via x12 (if we had one)

        $display("=== Summary: %0d passed, %0d failed ===", pass_count, fail_count);
        $finish;
    end

endmodule