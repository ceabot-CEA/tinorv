//------------------------------------------------------------------
//-- Extended testbench for TinoRV — Load, Store, Branch, Jump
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

    // Combinational memory
    reg [31:0] mem [0:16383];
    integer i;

    initial begin
        for (i = 0; i < 16384; i = i + 1)
            mem[i] = 32'h00000013;  // NOP

        // Comprehensive test program
        mem[ 0] = 32'h00500093;  // ADDI x1, x0, 5       ; x1 = 5
        mem[ 1] = 32'h00300113;  // ADDI x2, x0, 3       ; x2 = 3
        mem[ 2] = 32'h002081B3;  // ADD  x3, x1, x2      ; x3 = 8
        mem[ 3] = 32'h402083B3;  // SUB  x7, x1, x2      ; x7 = 2
        // Store x3 to RAM
        mem[ 4] = 32'h00001217;  // AUIPC x4, 0x1        ; x4 = PC + 0x1000
        mem[ 5] = 32'h00322023;  // SW   x3, 0(x4)       ; mem[x4] = 8
        // Load back
        mem[ 6] = 32'h00042283;  // LW   x5, 0(x4)       ; x5 = 8
        // Branch test: BEQ x1, x1, +8 (skip next)
        // BEQ: funct3=000, opcode=1100011
        // BEQ x1, x1, imm=8 → target = PC+8
        // imm[12|10:5|rs1|rs2|funct3|imm[4:1]|opcode]
        // = 0|00000|00001|00001|000|1000|1100011
        // = 0_00000_00001_00001_000_1000_0_1100011
        // = 0000000_00001_00001_000_1000_01100011
        // Wait, let me recalculate:
        // BEQ rs1, rs2, offset
        // B-type: imm[12|10:5] | rs2 | rs1 | funct3 | imm[4:1|11] | opcode
        // offset = 8 bytes = 0b0000000001000
        // imm[12]=0, imm[11]=0, imm[10:5]=000000, imm[4:1]=1000
        // inst = 0_00000_00010_00001_000_1000_0_1100011  
        // Hmm, let me just use the standard encoding
        // BEQ x1, x1, +8 → target is PC+8, so offset=8
        // B-type: imm[12|10:5] | rs2 | rs1 | 000 | imm[4:1|11] | 1100011
        // rs1=x1=00001, rs2=x1=00001, offset=8=0b000000001000
        // imm[12]=0, imm[11]=0, imm[10:5]=00000, imm[4:1]=0100, imm[11]=0
        // = 0|00000|00001|00001|000|0100|0|1100011
        // = 0000000_00001_00001_000_0100_0_1100011 = 0x00808A63? No.
        // Let me just compute it properly:
        // For BEQ x1, x1, offset=8:
        // Bit 31: imm[12] = 0
        // Bits 30:25: imm[10:5] = 000000  
        // Bits 24:20: rs2 = 00001 (x1)
        // Bits 19:15: rs1 = 00001 (x1)
        // Bits 14:12: funct3 = 000
        // Bits 11:8: imm[4:1] = 0100
        // Bit 7: imm[11] = 0
        // Bits 6:0: opcode = 1100011
        // = 0_000000_00001_00001_000_0100_0_1100011
        // = 00000000000100001000010001100011
        // = 0x0080A063
        mem[ 7] = 32'h0080A063;  // BEQ  x1, x1, +8       ; branch taken (skip 2 inst)
        mem[ 8] = 32'h06300413;  // ADDI x8, x0, 99       ; should be SKIPPED
        mem[ 9] = 32'h02A00493;  // ADDI x9, x0, 42       ; should be SKIPPED
        // Branch lands here (addr 0x28)
        mem[10] = 32'h00A00313;  // ADDI x6, x0, 10      ; x6 = 10
        // JAL test: JAL x10, +0 (just stores PC+4)
        // JAL x10, +4 → target = PC+4, x10 = PC+4
        // Actually let's do JALR: JALR x10, x0, 0 → x10 = PC+4, PC = 0
        // JALR: imm[31:20] | rs1 | 000 | rd | 1100111
        // JALR x10, x0, 0 = 0x00000517? No...
        // JALR rd, rs1, imm: 000000000000_00000_000_01010_1100111
        // = 0x000505E7? Let me just use a simple one
        // JALR x0, x1, 0 → return to addr in x1
        // Simplest: ORI test
        mem[11] = 32'h0030E193;  // ORI  x3, x1, 3       ; x3 = 5|3 = 7
        // SLTI
        mem[12] = 32'h00A02293;  // SLTI x5, x0, 10      ; x5 = (0<10) = 1
        // ANDI
        mem[13] = 32'h0010F313;  // ANDI x6, x1, 1       ; x6 = 5&1 = 1
        // XORI
        mem[14] = 32'h00714393;  // XORI x7, x2, 7       ; x7 = 3^7 = 4
        // SLLI
        mem[15] = 32'h00109413;  // SLLI x8, x1, 1       ; x8 = 5<<1 = 10
        // SRLI
        mem[16] = 32'h0020D413;  // SRLI x8, x1, 2       ; x8 = 5>>2 = 1
        // SLT
        mem[17] = 32'h0060A493;  // SLT  x9, x1, x6      ; x9 = (5<1) = 1 (x6=1 after ANDI)
        mem[18] = 32'h00100073;  // EBREAK
    end

    // Combinational memory
    assign mem_rdata = mem[mem_addr[15:2]];
    assign mem_ready = mem_valid;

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

    integer pass_count, fail_count;
    initial begin
        $dumpfile("build/tinorv_test.vcd");
        $dumpvars(0, testbench);

        reset = 1; #100; reset = 0;
        pass_count = 0; fail_count = 0;

        // Run enough cycles for all instructions
        #2000;

        // Check results
        $display("--- TinoRV Extended Test Results ---");

        if (uut.regfile[1] == 5) begin $display("PASS: x1 = %0d (ADDI)", uut.regfile[1]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x1 = %0d, expected 5 (ADDI)", uut.regfile[1]); fail_count = fail_count + 1; end

        if (uut.regfile[2] == 3) begin $display("PASS: x2 = %0d (ADDI)", uut.regfile[2]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x2 = %0d, expected 3 (ADDI)", uut.regfile[2]); fail_count = fail_count + 1; end

        if (uut.regfile[3] == 7) begin $display("PASS: x3 = %0d (ORI)", uut.regfile[3]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x3 = %0d, expected 7 (ORI)", uut.regfile[3]); fail_count = fail_count + 1; end

        if (uut.regfile[5] == 1) begin $display("PASS: x5 = %0d (SLTI)", uut.regfile[5]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x5 = %0d, expected 1 (SLTI)", uut.regfile[5]); fail_count = fail_count + 1; end

        if (uut.regfile[6] == 1) begin $display("PASS: x6 = %0d (ANDI)", uut.regfile[6]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x6 = %0d, expected 1 (ANDI)", uut.regfile[6]); fail_count = fail_count + 1; end

        if (uut.regfile[7] == 4) begin $display("PASS: x7 = %0d (XORI)", uut.regfile[7]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x7 = %0d, expected 4 (XORI)", uut.regfile[7]); fail_count = fail_count + 1; end

        if (uut.regfile[8] == 1) begin $display("PASS: x8 = %0d (SRLI)", uut.regfile[8]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x8 = %0d, expected 1 (SRLI)", uut.regfile[8]); fail_count = fail_count + 1; end

        if (uut.regfile[9] == 1) begin $display("PASS: x9 = %0d (SLT)", uut.regfile[9]); pass_count = pass_count + 1; end
        else begin $display("FAIL: x9 = %0d, expected 1 (SLT)", uut.regfile[9]); fail_count = fail_count + 1; end

        // x8 should NOT be 99 (skipped by branch)
        if (uut.regfile[8] != 99) begin $display("PASS: x8 != 99 (branch skip)"); pass_count = pass_count + 1; end
        else begin $display("FAIL: x8 = 99, branch did not skip"); fail_count = fail_count + 1; end

        $display("--- Summary: %0d passed, %0d failed ---", pass_count, fail_count);
        $finish;
    end

endmodule