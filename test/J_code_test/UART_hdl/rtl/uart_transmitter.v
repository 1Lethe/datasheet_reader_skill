// uart_transmitter.v — UART Transmitter with FIFO
module uart_transmitter (
    input  wire       clk,
    input  wire       rst,
    input  wire       baud_tick,
    // Data interface
    input  wire       tx_push,
    input  wire [7:0] tx_data,
    input  wire       fifo_clear,
    // LCR config
    input  wire [1:0] lcr_wls,    // word length: 00=5,01=6,10=7,11=8
    input  wire       lcr_stb,    // stop bits
    input  wire       lcr_pen,    // parity enable
    input  wire       lcr_eps,    // even parity select
    input  wire       lcr_sp,     // stick parity
    input  wire       lcr_bc,     // break control
    // Status
    output wire       tx_fifo_empty,
    output wire       tx_fifo_full,
    output wire       tx_empty,   // FIFO and shift register both empty
    output reg  [4:0] tx_fifo_count,
    // Serial output
    output reg        stx_o
);

// TX FIFO
wire [7:0] fifo_dout;
wire       fifo_empty, fifo_full;
wire [4:0] fifo_count_w;
reg        fifo_pop;

uart_fifo #(.DATA_W(8), .DEPTH(16), .ADDR_W(4)) tx_fifo (
    .clk(clk), .rst(rst), .clear(fifo_clear),
    .push(tx_push && !fifo_full), .pop(fifo_pop),
    .din(tx_data), .dout(fifo_dout),
    .full(fifo_full), .empty(fifo_empty), .count(fifo_count_w)
);

assign tx_fifo_empty = fifo_empty;
assign tx_fifo_full  = fifo_full;
always @(*) tx_fifo_count = fifo_count_w;

// Transmitter FSM
localparam TX_IDLE  = 3'd0,
           TX_START = 3'd1,
           TX_DATA  = 3'd2,
           TX_PAR   = 3'd3,
           TX_STOP  = 3'd4,
           TX_STOP2 = 3'd5;

reg [2:0] state;
reg [3:0] tick_cnt;  // 16x counter
reg [2:0] bit_cnt;
reg [7:0] shift_reg;
reg       shift_empty;
reg       parity_bit;

wire [3:0] data_bits = {2'b00, lcr_wls} + 4'd5; // 5,6,7,8

assign tx_empty = fifo_empty && shift_empty;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state       <= TX_IDLE;
        stx_o       <= 1'b1;
        tick_cnt    <= 0;
        bit_cnt     <= 0;
        shift_reg   <= 0;
        shift_empty <= 1'b1;
        fifo_pop    <= 1'b0;
        parity_bit  <= 0;
    end else begin
        fifo_pop <= 1'b0;

        if (lcr_bc) begin
            stx_o <= 1'b0; // break condition
        end else begin
            case (state)
                TX_IDLE: begin
                    stx_o <= 1'b1;
                    if (!fifo_empty && baud_tick) begin
                        shift_reg   <= fifo_dout;
                        shift_empty <= 1'b0;
                        fifo_pop    <= 1'b1;
                        state       <= TX_START;
                        tick_cnt    <= 0;
                        parity_bit  <= 0;
                    end
                end

                TX_START: begin
                    stx_o <= 1'b0; // start bit
                    if (baud_tick) begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt <= 0;
                            bit_cnt  <= 0;
                            state    <= TX_DATA;
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end

                TX_DATA: begin
                    stx_o <= shift_reg[0];
                    if (baud_tick) begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt   <= 0;
                            parity_bit <= parity_bit ^ shift_reg[0];
                            shift_reg  <= {1'b0, shift_reg[7:1]};
                            if (bit_cnt == data_bits - 1) begin
                                state <= lcr_pen ? TX_PAR : TX_STOP;
                            end else begin
                                bit_cnt <= bit_cnt + 1;
                            end
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end

                TX_PAR: begin
                    if (lcr_sp) begin
                        stx_o <= lcr_eps ? 1'b0 : 1'b1; // stick parity
                    end else begin
                        stx_o <= lcr_eps ? ~parity_bit : parity_bit; // even/odd
                    end
                    if (baud_tick) begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt <= 0;
                            state    <= TX_STOP;
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end

                TX_STOP: begin
                    stx_o <= 1'b1; // stop bit
                    if (baud_tick) begin
                        if (tick_cnt == 4'd15) begin
                            tick_cnt <= 0;
                            if (lcr_stb && lcr_wls == 2'b00) begin
                                // 1.5 stop bits for 5-bit mode: extra 8 ticks
                                state <= TX_STOP2;
                            end else if (lcr_stb) begin
                                // 2 stop bits
                                state <= TX_STOP2;
                            end else begin
                                shift_empty <= 1'b1;
                                state <= TX_IDLE;
                            end
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end

                TX_STOP2: begin
                    stx_o <= 1'b1;
                    if (baud_tick) begin
                        if (lcr_wls == 2'b00 && tick_cnt == 4'd7) begin
                            // 1.5 stop: only 8 extra ticks
                            tick_cnt    <= 0;
                            shift_empty <= 1'b1;
                            state       <= TX_IDLE;
                        end else if (tick_cnt == 4'd15) begin
                            tick_cnt    <= 0;
                            shift_empty <= 1'b1;
                            state       <= TX_IDLE;
                        end else begin
                            tick_cnt <= tick_cnt + 1;
                        end
                    end
                end

                default: state <= TX_IDLE;
            endcase
        end
    end
end

endmodule
