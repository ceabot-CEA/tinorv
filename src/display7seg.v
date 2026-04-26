//------------------------------------------------------------------
//-- 7-Segment Display Controller for TinoRV SoC
//-- PMOD-DTx2 (common anode, 2 digits, multiplexed)
//-- 
//-- Memory-mapped at 0x10000004:
//--   bits [7:0] = value to display (0-99)
//--   bit  [8]   = digit select override (0=ones, 1=tens)
//-- 
//-- Hardware auto-multiplexes at ~100Hz per digit.
//-- Uses BCD lookup instead of division for LUT efficiency.
//------------------------------------------------------------------

module display7seg (
    input        clk,         // 12 MHz
    input        reset,
    input  [7:0] seg_val,    // Value to display (0-99)
    input        seg_update,  // Pulse to latch new value (unused, always 1)
    output [6:0] seg_out,     // {A,B,C,D,E,F,G} active low (common anode)
    output       sel_out      // Digit select: 0=ones, 1=tens
);

    // ============================================================
    // Multiplexing counter (~100Hz per digit)
    // 12 MHz / 60000 = 200 Hz toggle = 100 Hz per digit
    // ============================================================
    localparam MUX_DIV = 16'd60000;
    reg [15:0] mux_counter = 0;
    reg        digit_sel = 0;

    always @(posedge clk) begin
        if (reset) begin
            mux_counter <= 0;
            digit_sel <= 0;
        end else begin
            if (mux_counter == MUX_DIV - 1) begin
                mux_counter <= 0;
                digit_sel <= ~digit_sel;
            end else begin
                mux_counter <= mux_counter + 1;
            end
        end
    end

    // ============================================================
    // BCD digit extraction via lookup (no division!)
    // ============================================================
    reg [3:0] digit;
    always @(*) begin
        case (seg_val)
            8'd0:  digit = digit_sel ? 4'd0 : 4'd0;
            8'd1:  digit = digit_sel ? 4'd0 : 4'd1;
            8'd2:  digit = digit_sel ? 4'd0 : 4'd2;
            8'd3:  digit = digit_sel ? 4'd0 : 4'd3;
            8'd4:  digit = digit_sel ? 4'd0 : 4'd4;
            8'd5:  digit = digit_sel ? 4'd0 : 4'd5;
            8'd6:  digit = digit_sel ? 4'd0 : 4'd6;
            8'd7:  digit = digit_sel ? 4'd0 : 4'd7;
            8'd8:  digit = digit_sel ? 4'd0 : 4'd8;
            8'd9:  digit = digit_sel ? 4'd0 : 4'd9;
            8'd10: digit = digit_sel ? 4'd1 : 4'd0;
            8'd11: digit = digit_sel ? 4'd1 : 4'd1;
            8'd12: digit = digit_sel ? 4'd1 : 4'd2;
            8'd13: digit = digit_sel ? 4'd1 : 4'd3;
            8'd14: digit = digit_sel ? 4'd1 : 4'd4;
            8'd15: digit = digit_sel ? 4'd1 : 4'd5;
            8'd16: digit = digit_sel ? 4'd1 : 4'd6;
            8'd17: digit = digit_sel ? 4'd1 : 4'd7;
            8'd18: digit = digit_sel ? 4'd1 : 4'd8;
            8'd19: digit = digit_sel ? 4'd1 : 4'd9;
            8'd20: digit = digit_sel ? 4'd2 : 4'd0;
            8'd21: digit = digit_sel ? 4'd2 : 4'd1;
            8'd22: digit = digit_sel ? 4'd2 : 4'd2;
            8'd23: digit = digit_sel ? 4'd2 : 4'd3;
            8'd24: digit = digit_sel ? 4'd2 : 4'd4;
            8'd25: digit = digit_sel ? 4'd2 : 4'd5;
            8'd26: digit = digit_sel ? 4'd2 : 4'd6;
            8'd27: digit = digit_sel ? 4'd2 : 4'd7;
            8'd28: digit = digit_sel ? 4'd2 : 4'd8;
            8'd29: digit = digit_sel ? 4'd2 : 4'd9;
            8'd30: digit = digit_sel ? 4'd3 : 4'd0;
            8'd31: digit = digit_sel ? 4'd3 : 4'd1;
            8'd32: digit = digit_sel ? 4'd3 : 4'd2;
            8'd33: digit = digit_sel ? 4'd3 : 4'd3;
            8'd34: digit = digit_sel ? 4'd3 : 4'd4;
            8'd35: digit = digit_sel ? 4'd3 : 4'd5;
            8'd36: digit = digit_sel ? 4'd3 : 4'd6;
            8'd37: digit = digit_sel ? 4'd3 : 4'd7;
            8'd38: digit = digit_sel ? 4'd3 : 4'd8;
            8'd39: digit = digit_sel ? 4'd3 : 4'd9;
            8'd40: digit = digit_sel ? 4'd4 : 4'd0;
            8'd41: digit = digit_sel ? 4'd4 : 4'd1;
            8'd42: digit = digit_sel ? 4'd4 : 4'd2;
            8'd43: digit = digit_sel ? 4'd4 : 4'd3;
            8'd44: digit = digit_sel ? 4'd4 : 4'd4;
            8'd45: digit = digit_sel ? 4'd4 : 4'd5;
            8'd46: digit = digit_sel ? 4'd4 : 4'd6;
            8'd47: digit = digit_sel ? 4'd4 : 4'd7;
            8'd48: digit = digit_sel ? 4'd4 : 4'd8;
            8'd49: digit = digit_sel ? 4'd4 : 4'd9;
            8'd50: digit = digit_sel ? 4'd5 : 4'd0;
            8'd51: digit = digit_sel ? 4'd5 : 4'd1;
            8'd52: digit = digit_sel ? 4'd5 : 4'd2;
            8'd53: digit = digit_sel ? 4'd5 : 4'd3;
            8'd54: digit = digit_sel ? 4'd5 : 4'd4;
            8'd55: digit = digit_sel ? 4'd5 : 4'd5;
            8'd56: digit = digit_sel ? 4'd5 : 4'd6;
            8'd57: digit = digit_sel ? 4'd5 : 4'd7;
            8'd58: digit = digit_sel ? 4'd5 : 4'd8;
            8'd59: digit = digit_sel ? 4'd5 : 4'd9;
            8'd60: digit = digit_sel ? 4'd6 : 4'd0;
            8'd61: digit = digit_sel ? 4'd6 : 4'd1;
            8'd62: digit = digit_sel ? 4'd6 : 4'd2;
            8'd63: digit = digit_sel ? 4'd6 : 4'd3;
            8'd64: digit = digit_sel ? 4'd6 : 4'd4;
            8'd65: digit = digit_sel ? 4'd6 : 4'd5;
            8'd66: digit = digit_sel ? 4'd6 : 4'd6;
            8'd67: digit = digit_sel ? 4'd6 : 4'd7;
            8'd68: digit = digit_sel ? 4'd6 : 4'd8;
            8'd69: digit = digit_sel ? 4'd6 : 4'd9;
            8'd70: digit = digit_sel ? 4'd7 : 4'd0;
            8'd71: digit = digit_sel ? 4'd7 : 4'd1;
            8'd72: digit = digit_sel ? 4'd7 : 4'd2;
            8'd73: digit = digit_sel ? 4'd7 : 4'd3;
            8'd74: digit = digit_sel ? 4'd7 : 4'd4;
            8'd75: digit = digit_sel ? 4'd7 : 4'd5;
            8'd76: digit = digit_sel ? 4'd7 : 4'd6;
            8'd77: digit = digit_sel ? 4'd7 : 4'd7;
            8'd78: digit = digit_sel ? 4'd7 : 4'd8;
            8'd79: digit = digit_sel ? 4'd7 : 4'd9;
            8'd80: digit = digit_sel ? 4'd8 : 4'd0;
            8'd81: digit = digit_sel ? 4'd8 : 4'd1;
            8'd82: digit = digit_sel ? 4'd8 : 4'd2;
            8'd83: digit = digit_sel ? 4'd8 : 4'd3;
            8'd84: digit = digit_sel ? 4'd8 : 4'd4;
            8'd85: digit = digit_sel ? 4'd8 : 4'd5;
            8'd86: digit = digit_sel ? 4'd8 : 4'd6;
            8'd87: digit = digit_sel ? 4'd8 : 4'd7;
            8'd88: digit = digit_sel ? 4'd8 : 4'd8;
            8'd89: digit = digit_sel ? 4'd8 : 4'd9;
            8'd90: digit = digit_sel ? 4'd9 : 4'd0;
            8'd91: digit = digit_sel ? 4'd9 : 4'd1;
            8'd92: digit = digit_sel ? 4'd9 : 4'd2;
            8'd93: digit = digit_sel ? 4'd9 : 4'd3;
            8'd94: digit = digit_sel ? 4'd9 : 4'd4;
            8'd95: digit = digit_sel ? 4'd9 : 4'd5;
            8'd96: digit = digit_sel ? 4'd9 : 4'd6;
            8'd97: digit = digit_sel ? 4'd9 : 4'd7;
            8'd98: digit = digit_sel ? 4'd9 : 4'd8;
            8'd99: digit = digit_sel ? 4'd9 : 4'd9;
            default: digit = digit_sel ? 4'd9 : 4'd9;
        endcase
    end

    // ============================================================
    // Common anode encoding: 0=ON, 1=OFF
    // Segment order: {A, B, C, D, E, F, G}
    // ============================================================
    reg [6:0] seg_encode;
    always @(*) begin
        case (digit)
            4'h0: seg_encode = 7'b0000001;
            4'h1: seg_encode = 7'b1001111;
            4'h2: seg_encode = 7'b0010010;
            4'h3: seg_encode = 7'b0000110;
            4'h4: seg_encode = 7'b1001100;
            4'h5: seg_encode = 7'b0100100;
            4'h6: seg_encode = 7'b0100000;
            4'h7: seg_encode = 7'b0001111;
            4'h8: seg_encode = 7'b0000000;
            4'h9: seg_encode = 7'b0000100;
            default: seg_encode = 7'b1111110;  // dash
        endcase
    end

    assign seg_out = seg_encode;
    assign sel_out = digit_sel;

endmodule