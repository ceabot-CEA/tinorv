//------------------------------------------------------------------
//-- TinoRV — Minimal RV32I Core for iCE40-HX4K
//-- Revision 3: Cleaned up, verified
//--
//-- Architecture: Multi-cycle, single-issue, in-order
//-- 32 registers (x0 hardwired to 0)
//-- RV32I base (40 instructions)
//-- Single-port memory interface, combinational read
//------------------------------------------------------------------

module tinorv #(
    parameter RESET_ADDR = 32'h00000000
)(
    input         clk,
    input         reset,

    // Memory interface
    output        mem_valid,
    output        mem_instr,
    input         mem_ready,
    output [31:0] mem_addr,
    output [31:0] mem_wdata,
    output [ 3:0] mem_wstrb,
    input  [31:0] mem_rdata,

    // Interrupts (not yet implemented)
    input  [31:0] irq
);

    // ============================================================
    // RV32I Opcodes
    // ============================================================
    localparam [6:0]
        OPC_LUI    = 7'b0110111,
        OPC_AUIPC  = 7'b0010111,
        OPC_JAL    = 7'b1101111,
        OPC_JALR   = 7'b1100111,
        OPC_BRANCH = 7'b1100011,
        OPC_LOAD   = 7'b0000011,
        OPC_STORE  = 7'b0100011,
        OPC_IMM    = 7'b0010011,
        OPC_REG    = 7'b0110011,
        OPC_FENCE  = 7'b0001111,
        OPC_SYSTEM = 7'b1110011;

    // ============================================================
    // State machine
    // ============================================================
    localparam [2:0]
        S_FETCH  = 3'd0,
        S_DECODE = 3'd1,
        S_EXEC   = 3'd2,
        S_MEM_RD = 3'd3,
        S_MEM_WR = 3'd4,
        S_WB     = 3'd5;

    reg [2:0] state;

    // ============================================================
    // Registers
    // ============================================================
    reg [31:0] regfile [0:31];
    reg [31:0] pc;
    reg [31:0] insn_reg;
    reg [31:0] alu_out;
    reg [31:0] mem_out;

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            regfile[i] = 32'b0;
    end

    // ============================================================
    // Instruction fields
    // ============================================================
    wire [6:0] opcode = insn_reg[6:0];
    wire [2:0] funct3 = insn_reg[14:12];
    wire [6:0] funct7 = insn_reg[31:25];
    wire [4:0] rs1    = insn_reg[19:15];
    wire [4:0] rs2    = insn_reg[24:20];
    wire [4:0] rd     = insn_reg[11:7];

    wire [31:0] rs1_val = (rs1 == 5'b0) ? 32'b0 : regfile[rs1];
    wire [31:0] rs2_val = (rs2 == 5'b0) ? 32'b0 : regfile[rs2];

    // ============================================================
    // Immediate decode
    // ============================================================
    wire [31:0] imm_i = {{20{insn_reg[31]}}, insn_reg[31:20]};
    wire [31:0] imm_s = {{20{insn_reg[31]}}, insn_reg[31:25], insn_reg[11:7]};
    wire [31:0] imm_b = {{19{insn_reg[31]}}, insn_reg[31], insn_reg[7], insn_reg[30:25], insn_reg[11:8], 1'b0};
    wire [31:0] imm_u = {insn_reg[31:12], 12'b0};
    wire [31:0] imm_j = {{12{insn_reg[31]}}, insn_reg[19:12], insn_reg[20], insn_reg[30:25], insn_reg[24:21], 1'b0};

    // ============================================================
    // ALU
    // ============================================================
    reg [31:0] alu_result;
    always @(*) begin
        case (opcode)
            OPC_IMM: begin
                case (funct3)
                    3'b000: alu_result = rs1_val + imm_i;
                    3'b010: alu_result = ($signed(rs1_val) < $signed(imm_i)) ? 32'd1 : 32'd0;
                    3'b011: alu_result = (rs1_val < imm_i) ? 32'd1 : 32'd0;
                    3'b100: alu_result = rs1_val ^ imm_i;
                    3'b110: alu_result = rs1_val | imm_i;
                    3'b111: alu_result = rs1_val & imm_i;
                    3'b001: alu_result = rs1_val << imm_i[4:0];
                    3'b101: alu_result = funct7[5] ?
                                          ($signed(rs1_val) >>> imm_i[4:0]) :
                                          (rs1_val >> imm_i[4:0]);
                    default: alu_result = 32'b0;
                endcase
            end
            OPC_REG: begin
                case (funct3)
                    3'b000: alu_result = funct7[5] ? rs1_val - rs2_val : rs1_val + rs2_val;
                    3'b001: alu_result = rs1_val << rs2_val[4:0];
                    3'b010: alu_result = ($signed(rs1_val) < $signed(rs2_val)) ? 32'd1 : 32'd0;
                    3'b011: alu_result = (rs1_val < rs2_val) ? 32'd1 : 32'd0;
                    3'b100: alu_result = rs1_val ^ rs2_val;
                    3'b101: alu_result = funct7[5] ?
                                          ($signed(rs1_val) >>> rs2_val[4:0]) :
                                          (rs1_val >> rs2_val[4:0]);
                    3'b110: alu_result = rs1_val | rs2_val;
                    3'b111: alu_result = rs1_val & rs2_val;
                    default: alu_result = 32'b0;
                endcase
            end
            OPC_LUI:   alu_result = imm_u;
            OPC_AUIPC: alu_result = pc + imm_u;
            OPC_JAL:   alu_result = pc + 32'd4;
            OPC_JALR:  alu_result = pc + 32'd4;
            OPC_LOAD:  alu_result = rs1_val + imm_i;
            OPC_STORE: alu_result = rs1_val + imm_s;
            default:   alu_result = 32'b0;
        endcase
    end

    // ============================================================
    // Branch comparator
    // ============================================================
    reg branch_taken;
    always @(*) begin
        case (funct3)
            3'b000: branch_taken = (rs1_val == rs2_val);
            3'b001: branch_taken = (rs1_val != rs2_val);
            3'b100: branch_taken = ($signed(rs1_val) < $signed(rs2_val));
            3'b101: branch_taken = ($signed(rs1_val) >= $signed(rs2_val));
            3'b110: branch_taken = (rs1_val < rs2_val);
            3'b111: branch_taken = (rs1_val >= rs2_val);
            default: branch_taken = 1'b0;
        endcase
    end

    // ============================================================
    // Memory interface
    // ============================================================
    assign mem_valid = (state == S_FETCH) || (state == S_MEM_RD) || (state == S_MEM_WR);
    assign mem_instr = (state == S_FETCH);
    assign mem_addr  = (state == S_FETCH) ? pc :
                       (state == S_MEM_WR) ? (rs1_val + imm_s) : alu_out;
    assign mem_wdata = rs2_val;
    assign mem_wstrb = (state == S_MEM_WR) ?
                       ((funct3 == 3'b000) ? 4'b0001 :
                        (funct3 == 3'b001) ? 4'b0011 : 4'b1111) : 4'b0000;

    // Load sign extension
    reg [31:0] load_data;
    always @(*) begin
        case (funct3)
            3'b000: load_data = {{24{mem_rdata[7]}}, mem_rdata[7:0]};
            3'b001: load_data = {{16{mem_rdata[15]}}, mem_rdata[15:0]};
            3'b010: load_data = mem_rdata;
            3'b100: load_data = {24'b0, mem_rdata[7:0]};
            3'b101: load_data = {16'b0, mem_rdata[15:0]};
            default: load_data = mem_rdata;
        endcase
    end

    // ============================================================
    // State machine
    // ============================================================
    always @(posedge clk) begin
        if (reset) begin
            state <= S_FETCH;
            pc <= RESET_ADDR;
            insn_reg <= 32'h00000013;  // NOP
        end else begin
            case (state)
                S_FETCH: begin
                    if (mem_ready) begin
                        insn_reg <= mem_rdata;
                        state <= S_DECODE;
                    end
                end

                S_DECODE: begin
                    case (opcode)
                        OPC_LUI, OPC_AUIPC: begin
                            alu_out <= alu_result;
                            state <= S_WB;
                        end

                        OPC_JAL: begin
                            alu_out <= alu_result;
                            pc <= pc + imm_j;
                            state <= S_WB;
                        end

                        OPC_JALR: begin
                            alu_out <= alu_result;
                            pc <= (rs1_val + imm_i) & ~32'b1;
                            state <= S_WB;
                        end

                        OPC_IMM, OPC_REG: begin
                            alu_out <= alu_result;
                            state <= S_WB;
                        end

                        OPC_BRANCH: begin
                            if (branch_taken)
                                pc <= pc + imm_b;
                            else
                                pc <= pc + 32'd4;
                            state <= S_FETCH;
                        end

                        OPC_LOAD: begin
                            alu_out <= alu_result;
                            state <= S_MEM_RD;
                        end

                        OPC_STORE: begin
                            alu_out <= alu_result;
                            state <= S_MEM_WR;
                        end

                        OPC_FENCE, OPC_SYSTEM: begin
                            pc <= pc + 32'd4;
                            state <= S_FETCH;
                        end

                        default: begin
                            pc <= pc + 32'd4;
                            state <= S_FETCH;
                        end
                    endcase
                end

                S_MEM_RD: begin
                    if (mem_ready) begin
                        mem_out <= load_data;
                        state <= S_WB;
                    end
                end

                S_MEM_WR: begin
                    if (mem_ready) begin
                        pc <= pc + 32'd4;
                        state <= S_FETCH;
                    end
                end

                S_WB: begin
                    if (rd != 5'b0) begin
                        if (opcode == OPC_LOAD)
                            regfile[rd] <= mem_out;
                        else
                            regfile[rd] <= alu_out;
                    end
                    if (opcode != OPC_JAL && opcode != OPC_JALR)
                        pc <= pc + 32'd4;
                    state <= S_FETCH;
                end

                default: state <= S_FETCH;
            endcase
        end
    end

endmodule