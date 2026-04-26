//------------------------------------------------------------------
//-- SB_RAM40_4K simulation model for iverilog
//-- 256 x 16-bit synchronous/asynchronous RAM
//------------------------------------------------------------------

module SB_RAM40_4K #(
    parameter READ_MODE = 0,
    parameter WRITE_MODE = 0,
    parameter [255:0] INIT_0 = 256'h0,
    parameter [255:0] INIT_1 = 256'h0,
    parameter [255:0] INIT_2 = 256'h0,
    parameter [255:0] INIT_3 = 256'h0,
    parameter [255:0] INIT_4 = 256'h0,
    parameter [255:0] INIT_5 = 256'h0,
    parameter [255:0] INIT_6 = 256'h0,
    parameter [255:0] INIT_7 = 256'h0,
    parameter [255:0] INIT_8 = 256'h0,
    parameter [255:0] INIT_9 = 256'h0,
    parameter [255:0] INIT_A = 256'h0,
    parameter [255:0] INIT_B = 256'h0,
    parameter [255:0] INIT_C = 256'h0,
    parameter [255:0] INIT_D = 256'h0,
    parameter [255:0] INIT_E = 256'h0,
    parameter [255:0] INIT_F = 256'h0
)(
    output [15:0] RDATA,
    input  [7:0]  RADDR,
    input         RCLK,
    input         RCLKE,
    input         RE,
    input  [15:0] WDATA,
    input  [7:0]  WADDR,
    input         WCLK,
    input         WCLKE,
    input  [3:0]  WE
);

    reg [15:0] mem [0:255];

    integer i;
    initial begin
        // Initialize from INIT parameters
        for (i = 0; i < 16; i = i + 1) begin
            case (i)
                0:  mem[i] = INIT_0[i*16 +: 16];
                1:  mem[i] = INIT_0[i*16 +: 16];
                2:  mem[i] = INIT_0[i*16 +: 16];
                3:  mem[i] = INIT_0[i*16 +: 16];
                4:  mem[i] = INIT_0[i*16 +: 16];
                5:  mem[i] = INIT_0[i*16 +: 16];
                6:  mem[i] = INIT_0[i*16 +: 16];
                7:  mem[i] = INIT_0[i*16 +: 16];
                8:  mem[i] = INIT_0[i*16 +: 16];
                9:  mem[i] = INIT_0[i*16 +: 16];
                10: mem[i] = INIT_0[i*16 +: 16];
                11: mem[i] = INIT_0[i*16 +: 16];
                12: mem[i] = INIT_0[i*16 +: 16];
                13: mem[i] = INIT_0[i*16 +: 16];
                14: mem[i] = INIT_0[i*16 +: 16];
                15: mem[i] = INIT_0[i*16 +: 16];
                default: mem[i] = 16'h0;
            endcase
        end
    end

    // Full INIT initialization
    reg [255:0] init_data;
    initial begin
        // INIT_0 covers addresses 0-15
        for (i = 0; i < 16; i = i + 1)
            mem[i] = INIT_0[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[16+i] = INIT_1[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[32+i] = INIT_2[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[48+i] = INIT_3[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[64+i] = INIT_4[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[80+i] = INIT_5[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[96+i] = INIT_6[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[112+i] = INIT_7[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[128+i] = INIT_8[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[144+i] = INIT_9[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[160+i] = INIT_A[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[176+i] = INIT_B[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[192+i] = INIT_C[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[208+i] = INIT_D[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[224+i] = INIT_E[i*16 +: 16];
        for (i = 0; i < 16; i = i + 1)
            mem[240+i] = INIT_F[i*16 +: 16];
    end

    // Write logic
    always @(posedge WCLK) begin
        if (WCLKE && WE != 4'b0000) begin
            if (WE[0]) mem[WADDR][0] <= WDATA[0];
            if (WE[1]) mem[WADDR][1] <= WDATA[1];
            if (WE[2]) mem[WADDR][2] <= WDATA[2];
            if (WE[3]) mem[WADDR][3] <= WDATA[3];
            // For full word writes
            if (WE == 4'b1111) mem[WADDR] <= WDATA;
        end
    end

    // Read logic — READ_MODE=1 means asynchronous
    reg [15:0] rdata_reg;
    always @(posedge RCLK) begin
        if (RCLKE && RE)
            rdata_reg <= mem[RADDR];
    end

    // In async mode (READ_MODE=1), output is combinational
    // In sync mode (READ_MODE=0), output is registered
    generate
        if (READ_MODE == 1)
            assign RDATA = mem[RADDR];
        else
            assign RDATA = rdata_reg;
    endgenerate

endmodule