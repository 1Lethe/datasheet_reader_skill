// uart_receiver.v — UART Receiver with 16x oversampling, error detection, FIFO
module uart_receiver (
    input  wire       clk,
    input  wire       rst,
    input  wire       baud_tick,
    input  wire       srx_i,       // serial input (active after loopback mux)
    input  wire       fifo_clear,
    input  wire       fifo_pop,    // read from RX FIFO
    // LCR config
    input  wire [1:0] lcr_wls,
    input  wire       lcr_stb,
    input  wire       lcr_pen,
    input  wire       lcr_eps,
    input  wire       lcr_sp,
    // FIFO trigger level
    input  wire [1:0] fifo_trigger,
    // Outputs
    output wire [7:0] rx_data,
    output wire       rx_fifo_empty,
    output wire       rx_fifo_full,
    output reg  [4:0] rx_fifo_count,
    output reg        rx_trigger_reached,
    // Error flags (directly from top of FIFO or shift register)
    output reg        err_parity,
    output reg        err_framing,
    output reg        err_break,
    output reg        err_overrun,
    output reg        err_fifo,    // at least one error in FIFO
    // Timeout
    output reg        rx_timeout
);

wire [3:0] data_bits = {2'b00, lcr_wls} + 4'd5; // 5,6,7,8

// RX FIFO stores data[7:0] + {parity_err, frame_err, break_err} = 11 bits
wire [10:0] fifo_dout;
wire        fifo_empty, fifo_full;
wire [4:0]  fifo_count_w;
reg         fifo_push;
reg  [10:0] fifo_din;

uart_fifo #(.DATA_W(11), .DEPTH(16), .ADDR_W(4)) rx_fifo (
    .clk(clk), .rst(rst), .clear(fifo_clear),
    .push(fifo_push && !fifo_full), .pop(fifo_pop && !fifo_empty),
    .din(fifo_din), .dout(fifo_dout),
    .full(fifo_full), .empty(fifo_empty), .count(fifo_count_w)
);

assign rx_data       = fifo_dout[7:0];
assign rx_fifo_empty = fifo_empty;
assign rx_fifo_full  = fifo_full;
always @(*) rx_fifo_count = fifo_count_w;

// Error flags from FIFO top
always @(*) begin
    err_parity  = !fifo_empty && fifo_dout[8];
    err_framing = !fifo_empty && fifo_dout[9];
    err_break   = !fifo_empty && fifo_dout[10];
end

// Trigger level logic
reg [4:0] trigger_val;
always @(*) begin
    case (fifo_trigger)
        2'b00: trigger_val = 5'd1;
        2'b01: trigger_val = 5'd4;
        2'b10: trigger_val = 5'd8;
        2'b11: trigger_val = 5'd14;
    endcase
    rx_trigger_reached = (fifo_count_w >= trigger_val);
end

// Receiver FSM
localparam RX_IDLE  = 3'd0,
           RX_START = 3'd1,
           RX_DATA  = 3'd2,
           RX_PAR   = 3'd3,
           RX_STOP  = 3'd4;

reg [2:0] state;
reg [3:0] tick_cnt;
reg [2:0] bit_cnt;
reg [7:0] shift_reg;
reg       parity_acc;
reg       par_err, frm_err, brk_err;

// Timeout counter (4 character times without activity)
reg [15:0] timeout_cnt;
wire [15:0] char_time = (data_bits + lcr_pen + (lcr_stb ? 2 : 1) + 1) * 16;

always @(posedge clk or posedge rst) begin
    if (rst || fifo_clear) begin
        timeout_cnt <= 0;
        rx_timeout  <= 0;
    end else if (fifo_push || (fifo_pop && !fifo_empty)) begin
        timeout_cnt <= 0;
        rx_timeout  <= 0;
    end else if (!fifo_empty && baud_tick) begin
        if (timeout_cnt >= char_time * 4) begin
            rx_timeout <= 1'b1;
        end else begin
            timeout_cnt <= timeout_cnt + 1;
        end
    end else if (fifo_empty) begin
        timeout_cnt <= 0;
        rx_timeout  <= 0;
    end
end

// Error in FIFO tracking
reg err_fifo_flag;
always @(posedge clk or posedge rst) begin
    if (rst || fifo_clear)
        err_fifo_flag <= 0;
    else if (fifo_push && (fifo_din[10] || fifo_din[9] || fifo_din[8]))
        err_fifo_flag <= 1;
    // Cleared on LSR read (handled externally)
end
always @(*) err_fifo = err_fifo_flag;

// Overrun detection
always @(posedge clk or posedge rst) begin
    if (rst || fifo_clear)
        err_overrun <= 0;
    else if (fifo_push && fifo_full)
        err_overrun <= 1;
    // Cleared on LSR read (handled externally)
end

// Main RX FSM
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state      <= RX_IDLE;
        tick_cnt   <= 0;
        bit_cnt    <= 0;
        shift_reg  <= 0;
        parity_acc <= 0;
        fifo_push  <= 0;
        fifo_din   <= 0;
        par_err    <= 0;
        frm_err    <= 0;
        brk_err    <= 0;
    end else begin
        fifo_push <= 1'b0;

        case (state)
            RX_IDLE: begin
                if (!srx_i && baud_tick) begin
                    // Possible start bit detected
                    state    <= RX_START;
                    tick_cnt <= 0;
                end
            end

            RX_START: begin
                if (baud_tick) begin
                    if (tick_cnt == 4'd7) begin
                        // Sample at middle of start bit
                        if (!srx_i) begin
                            // Valid start bit
                            tick_cnt   <= 0;
                            bit_cnt    <= 0;
                            shift_reg  <= 0;
                            parity_acc <= 0;
                            par_err    <= 0;
                            frm_err    <= 0;
                            brk_err    <= 0;
                            state      <= RX_DATA;
                        end else begin
                            // False start
                            state <= RX_IDLE;
                        end
                    end else begin
                        tick_cnt <= tick_cnt + 1;
                    end
                end
            end

            RX_DATA: begin
                if (baud_tick) begin
                    if (tick_cnt == 4'd15) begin
                        tick_cnt <= 0;
                        shift_reg[bit_cnt] <= srx_i;
                        parity_acc <= parity_acc ^ srx_i;
                        if (bit_cnt == data_bits - 1) begin
                            state <= lcr_pen ? RX_PAR : RX_STOP;
                        end else begin
                            bit_cnt <= bit_cnt + 1;
                        end
                    end else begin
                        tick_cnt <= tick_cnt + 1;
                    end
                end
            end

            RX_PAR: begin
                if (baud_tick) begin
                    if (tick_cnt == 4'd15) begin
                        tick_cnt <= 0;
                        // Check parity
                        if (lcr_sp) begin
                            // Stick parity
                            par_err <= (lcr_eps) ? (srx_i != 1'b0) : (srx_i != 1'b1);
                        end else begin
                            // Even/odd parity
                            par_err <= lcr_eps ? (parity_acc ^ srx_i) : ~(parity_acc ^ srx_i);
                        end
                        state <= RX_STOP;
                    end else begin
                        tick_cnt <= tick_cnt + 1;
                    end
                end
            end

            RX_STOP: begin
                if (baud_tick) begin
                    if (tick_cnt == 4'd15) begin
                        tick_cnt <= 0;
                        frm_err  <= !srx_i; // stop bit should be 1
                        // Break detection: all received bits are 0 and stop is 0
                        brk_err  <= (shift_reg == 8'd0) && !srx_i;
                        // Push to FIFO
                        fifo_din  <= {(shift_reg == 8'd0) && !srx_i,
                                      !srx_i, par_err, shift_reg[7:0]};
                        fifo_push <= 1'b1;
                        state     <= RX_IDLE;
                    end else begin
                        tick_cnt <= tick_cnt + 1;
                    end
                end
            end

            default: state <= RX_IDLE;
        endcase
    end
end

endmodule
