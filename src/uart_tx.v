//------------------------------------------------------------------
//-- Simple UART Transmitter (8N1, configurable baud)
//-- Minimal implementation for TinoRV SoC
//------------------------------------------------------------------

module uart_tx #(
    parameter CLK_FREQ = 12_000_000,   // 12 MHz
    parameter BAUD_RATE = 115200
)(
    input        clk,
    input        reset,
    input  [7:0] tx_data,
    input        tx_start,
    output       tx_busy,
    output       tx_line,
    output       tx_done
);

    localparam CLOCKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam HALF_BIT = CLOCKS_PER_BIT / 2;

    // State machine
    localparam [2:0]
        S_IDLE   = 3'd0,
        S_START  = 3'd1,
        S_DATA   = 3'd2,
        S_STOP   = 3'd3;

    reg [2:0]  state = S_IDLE;
    reg [31:0] clk_count = 0;
    reg [2:0]  bit_index = 0;
    reg [7:0]  shift_reg = 0;
    reg        tx_line_reg = 1;  // Idle high
    reg        busy_reg = 0;
    reg        done_pulse = 0;

    assign tx_line = tx_line_reg;
    assign tx_busy = busy_reg;
    assign tx_done = done_pulse;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
            tx_line_reg <= 1;
            busy_reg <= 0;
            done_pulse <= 0;
            clk_count <= 0;
            bit_index <= 0;
        end else begin
            done_pulse <= 0;

            case (state)
                S_IDLE: begin
                    if (tx_start) begin
                        shift_reg <= tx_data;
                        tx_line_reg <= 0;  // Start bit
                        busy_reg <= 1;
                        clk_count <= 0;
                        state <= S_START;
                    end
                end

                S_START: begin
                    if (clk_count == CLOCKS_PER_BIT - 1) begin
                        clk_count <= 0;
                        tx_line_reg <= shift_reg[0];
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        bit_index <= 0;
                        state <= S_DATA;
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_DATA: begin
                    if (clk_count == CLOCKS_PER_BIT - 1) begin
                        clk_count <= 0;
                        if (bit_index == 7) begin
                            tx_line_reg <= 1;  // Stop bit
                            state <= S_STOP;
                        end else begin
                            bit_index <= bit_index + 1;
                            tx_line_reg <= shift_reg[0];
                            shift_reg <= {1'b0, shift_reg[7:1]};
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_STOP: begin
                    if (clk_count == CLOCKS_PER_BIT - 1) begin
                        busy_reg <= 0;
                        done_pulse <= 1;
                        state <= S_IDLE;
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end
            endcase
        end
    end

endmodule