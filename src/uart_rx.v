//------------------------------------------------------------------
//-- Simple UART Receiver (8N1, configurable baud)
//-- Minimal implementation for TinoRV SoC
//------------------------------------------------------------------

module uart_rx #(
    parameter CLK_FREQ = 12_000_000,
    parameter BAUD_RATE = 115200
)(
    input        clk,
    input        reset,
    input        rx_line,
    output [7:0] rx_data,
    output       rx_valid,
    output       rx_idle
);

    localparam CLOCKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam HALF_BIT = CLOCKS_PER_BIT / 2;

    localparam [2:0]
        S_IDLE   = 3'd0,
        S_START  = 3'd1,
        S_DATA   = 3'd2,
        S_STOP   = 3'd3;

    reg [2:0]  state = S_IDLE;
    reg [31:0] clk_count = 0;
    reg [2:0]  bit_index = 0;
    reg [7:0]  shift_reg = 0;
    reg        valid_pulse = 0;
    reg [7:0]  rx_data_reg = 0;

    // Double-sync the RX line to avoid metastability
    reg rx_sync0 = 1, rx_sync1 = 1;
    always @(posedge clk) begin
        rx_sync0 <= rx_line;
        rx_sync1 <= rx_sync0;
    end

    assign rx_data  = rx_data_reg;
    assign rx_valid = valid_pulse;
    assign rx_idle  = (state == S_IDLE);

    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
            clk_count <= 0;
            bit_index <= 0;
            shift_reg <= 0;
            rx_data_reg <= 0;
            valid_pulse <= 0;
        end else begin
            valid_pulse <= 0;

            case (state)
                S_IDLE: begin
                    if (rx_sync1 == 0) begin  // Start bit detected
                        clk_count <= 0;
                        state <= S_START;
                    end
                end

                S_START: begin
                    if (clk_count == HALF_BIT - 1) begin
                        // Sample middle of start bit
                        if (rx_sync1 == 0) begin
                            clk_count <= 0;
                            bit_index <= 0;
                            state <= S_DATA;
                        end else begin
                            state <= S_IDLE;  // False start
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_DATA: begin
                    if (clk_count == CLOCKS_PER_BIT - 1) begin
                        clk_count <= 0;
                        shift_reg <= {rx_sync1, shift_reg[7:1]};
                        if (bit_index == 7) begin
                            state <= S_STOP;
                        end else begin
                            bit_index <= bit_index + 1;
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                S_STOP: begin
                    if (clk_count == CLOCKS_PER_BIT - 1) begin
                        rx_data_reg <= shift_reg;
                        valid_pulse <= 1;
                        state <= S_IDLE;
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end
            endcase
        end
    end

endmodule