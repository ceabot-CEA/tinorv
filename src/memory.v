//------------------------------------------------------------------
//-- Memory subsystem for TinoRV SoC — iCE40 BRAM-optimized
//-- Uses SB_RAM40_4K primitives for ROM and RAM
//-- Demo program: counter 0-99 on 7-segment display
//------------------------------------------------------------------

module memory #(
    parameter RESET_ADDR = 32'h00000000
)(
    input               clk,
    input               reset,

    input         mem_valid,
    input         mem_instr,
    output        mem_ready,
    input  [31:0] mem_addr,
    input  [31:0] mem_wdata,
    input  [ 3:0] mem_wstrb,
    output [31:0] mem_rdata,

    output [31:0] io_leds,
    output [ 7:0] io_seg,
    output        io_sel,
    output        io_uart_tx,
    input         io_uart_rx
);

    // ============================================================
    // Address decode (must be before RAM write enable)
    // ============================================================
    wire is_rom = (mem_addr < 32'h00000400);
    wire is_ram = (mem_addr >= 32'h00000400) && (mem_addr < 32'h00000800);
    wire is_io  = (mem_addr[31:28] == 4'h1);

    // ============================================================
    // ROM — 2x SB_RAM40_4K (256 x 16-bit each, 32-bit wide)
    // READ_MODE=1: asynchronous output
    // ============================================================
    wire [7:0] rom_addr = mem_addr[9:2];
    wire [15:0] rom_lo, rom_hi;

    SB_RAM40_4K #(
        .READ_MODE(1),
        .WRITE_MODE(0),
        .INIT_0(256'h0013F06F00939CE30313809314E3031301139EE3829302932223011300930537),
        .INIT_1(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_2(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_3(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_4(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_5(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_6(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_7(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_8(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_9(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_A(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_B(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_C(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_D(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_E(256'h0013001300130013001300130013001300130013001300130013001300130013),
        .INIT_F(256'h0013001300130013001300130013001300130013001300130013001300130013)
    ) rom_lo_inst (
        .RDATA(rom_lo),
        .RADDR(rom_addr),
        .RCLK(clk),
        .RCLKE(1'b1),
        .RE(1'b1),
        .WDATA(16'b0),
        .WADDR(8'b0),
        .WCLK(1'b0),
        .WCLKE(1'b0),
        .WE(4'b0000)
    );

    SB_RAM40_4K #(
        .READ_MODE(1),
        .WRITE_MODE(0),
        .INIT_0(256'h00007CDF0000FC6000A00010FE6100A00011FE02FFF20C800025000000001000),
        .INIT_1(256'h0),
        .INIT_2(256'h0),
        .INIT_3(256'h0),
        .INIT_4(256'h0),
        .INIT_5(256'h0),
        .INIT_6(256'h0),
        .INIT_7(256'h0),
        .INIT_8(256'h0),
        .INIT_9(256'h0),
        .INIT_A(256'h0),
        .INIT_B(256'h0),
        .INIT_C(256'h0),
        .INIT_D(256'h0),
        .INIT_E(256'h0),
        .INIT_F(256'h0)
    ) rom_hi_inst (
        .RDATA(rom_hi),
        .RADDR(rom_addr),
        .RCLK(clk),
        .RCLKE(1'b1),
        .RE(1'b1),
        .WDATA(16'b0),
        .WADDR(8'b0),
        .WCLK(1'b0),
        .WCLKE(1'b0),
        .WE(4'b0000)
    );

    // ============================================================
    // RAM — 2x SB_RAM40_4K (256 x 16-bit each)
    // ============================================================
    wire [7:0] ram_addr = mem_addr[9:2];
    wire [15:0] ram_lo, ram_hi;
    wire ram_we = mem_valid && is_ram && (mem_wstrb == 4'b1111);

    SB_RAM40_4K #(
        .READ_MODE(1),
        .WRITE_MODE(0)
    ) ram_lo_inst (
        .RDATA(ram_lo),
        .RADDR(ram_addr),
        .RCLK(clk),
        .RCLKE(1'b1),
        .RE(1'b1),
        .WDATA(mem_wdata[15:0]),
        .WADDR(ram_addr),
        .WCLK(clk),
        .WCLKE(1'b1),
        .WE(ram_we ? 4'b1111 : 4'b0000)
    );

    SB_RAM40_4K #(
        .READ_MODE(1),
        .WRITE_MODE(0)
    ) ram_hi_inst (
        .RDATA(ram_hi),
        .RADDR(ram_addr),
        .RCLK(clk),
        .RCLKE(1'b1),
        .RE(1'b1),
        .WDATA(mem_wdata[31:16]),
        .WADDR(ram_addr),
        .WCLK(clk),
        .WCLKE(1'b1),
        .WE(ram_we ? 4'b1111 : 4'b0000)
    );

    // ============================================================
    // I/O registers
    // ============================================================
    reg [31:0] io_leds_reg = 32'b0;
    reg [ 7:0] io_seg_reg = 8'h00;
    reg        io_sel_reg = 1'b0;

    // ============================================================
    // Output mux (combinational)
    // ============================================================
    reg [31:0] mem_rdata_reg;
    always @(*) begin
        mem_rdata_reg = 32'b0;
        if (mem_valid) begin
            if (is_rom)
                mem_rdata_reg = {rom_hi, rom_lo};
            else if (is_ram)
                mem_rdata_reg = {ram_hi, ram_lo};
            else if (is_io) begin
                case (mem_addr[15:0])
                    16'h0000: mem_rdata_reg = io_leds_reg;
                    16'h0004: mem_rdata_reg = {23'b0, io_sel_reg, io_seg_reg};
                    16'h0008: mem_rdata_reg = {24'b0, 8'h00};
                    16'h000C: mem_rdata_reg = {30'b0, 2'b10};
                    default:  mem_rdata_reg = 32'b0;
                endcase
            end
        end
    end

    assign mem_rdata = mem_rdata_reg;
    assign mem_ready = 1'b1;

    // ============================================================
    // I/O write (synchronous)
    // ============================================================
    always @(posedge clk) begin
        if (reset) begin
            io_leds_reg <= 32'b0;
            io_seg_reg <= 8'h00;
            io_sel_reg <= 1'b0;
        end else if (mem_valid && is_io && mem_wstrb != 4'b0000) begin
            case (mem_addr[15:0])
                16'h0000: io_leds_reg <= mem_wdata;
                16'h0004: begin
                    io_seg_reg <= mem_wdata[7:0];
                    io_sel_reg <= mem_wdata[8];
                end
                default: ;
            endcase
        end
    end

    assign io_leds    = io_leds_reg;
    assign io_seg     = io_seg_reg;
    assign io_sel    = io_sel_reg;
    assign io_uart_tx = 1'b1;

endmodule