// uart_top.v — UART16550 Top-level (8-bit WISHBONE interface)
`include "uart_defines.vh"

module uart_top (
    // WISHBONE interface
    input  wire        clk,
    input  wire        wb_rst_i,
    input  wire [2:0]  wb_addr_i,
    input  wire [7:0]  wb_dat_i,
    output reg  [7:0]  wb_dat_o,
    input  wire        wb_we_i,
    input  wire        wb_stb_i,
    input  wire        wb_cyc_i,
    output reg         wb_ack_o,
    // Interrupt
    output wire        int_o,
    // Serial
    output wire        stx_pad_o,
    input  wire        srx_pad_i,
    // Modem
    output wire        rts_pad_o,
    output wire        dtr_pad_o,
    input  wire        cts_pad_i,
    input  wire        dsr_pad_i,
    input  wire        ri_pad_i,
    input  wire        dcd_pad_i
);

// --- Registers ---
reg [7:0] ier;  // Interrupt Enable
reg [7:0] lcr;  // Line Control
reg [7:0] mcr;  // Modem Control
reg [7:0] fcr;  // FIFO Control (write-only, store trigger bits)
reg [7:0] dll, dlm; // Divisor Latches

wire       dlab = lcr[7];
wire [15:0] divisor = {dlm, dll};
wire       dl_valid = (divisor != 16'd0);

// --- Baud Rate Generator ---
wire baud_tick;
uart_baud_gen baud_gen (
    .clk(clk), .rst(wb_rst_i),
    .divisor(divisor), .dl_valid(dl_valid),
    .baud_tick(baud_tick)
);

// --- Loopback mux ---
wire loopback = mcr[4];
wire srx_internal = loopback ? stx_pad_o : srx_pad_i;

// --- Transmitter ---
wire       tx_push;
wire       tx_fifo_empty, tx_fifo_full, tx_empty;
wire [4:0] tx_fifo_count;
reg        tx_push_r;
reg  [7:0] tx_data_r;

uart_transmitter u_tx (
    .clk(clk), .rst(wb_rst_i), .baud_tick(baud_tick),
    .tx_push(tx_push_r), .tx_data(tx_data_r),
    .fifo_clear(fcr_rx_clear_pulse ? 1'b0 : fcr_tx_clear_pulse),
    .lcr_wls(lcr[1:0]), .lcr_stb(lcr[2]), .lcr_pen(lcr[3]),
    .lcr_eps(lcr[4]), .lcr_sp(lcr[5]), .lcr_bc(lcr[6]),
    .tx_fifo_empty(tx_fifo_empty), .tx_fifo_full(tx_fifo_full),
    .tx_empty(tx_empty), .tx_fifo_count(tx_fifo_count),
    .stx_o(stx_pad_o)
);

// --- Receiver ---
wire [7:0] rx_data;
wire       rx_fifo_empty, rx_fifo_full;
wire [4:0] rx_fifo_count;
wire       rx_trigger_reached;
wire       err_parity, err_framing, err_break, err_overrun, err_fifo;
wire       rx_timeout;
reg        rx_pop_r;

uart_receiver u_rx (
    .clk(clk), .rst(wb_rst_i), .baud_tick(baud_tick),
    .srx_i(srx_internal),
    .fifo_clear(fcr_rx_clear_pulse),
    .fifo_pop(rx_pop_r),
    .lcr_wls(lcr[1:0]), .lcr_stb(lcr[2]), .lcr_pen(lcr[3]),
    .lcr_eps(lcr[4]), .lcr_sp(lcr[5]),
    .fifo_trigger(fcr[7:6]),
    .rx_data(rx_data),
    .rx_fifo_empty(rx_fifo_empty), .rx_fifo_full(rx_fifo_full),
    .rx_fifo_count(rx_fifo_count),
    .rx_trigger_reached(rx_trigger_reached),
    .err_parity(err_parity), .err_framing(err_framing),
    .err_break(err_break), .err_overrun(err_overrun),
    .err_fifo(err_fifo), .rx_timeout(rx_timeout)
);

// --- FIFO clear pulses ---
reg fcr_rx_clear_pulse, fcr_tx_clear_pulse;

// --- LSR ---
wire [7:0] lsr;
assign lsr[0] = !rx_fifo_empty;       // Data Ready
assign lsr[1] = err_overrun;           // Overrun Error
assign lsr[2] = err_parity;            // Parity Error
assign lsr[3] = err_framing;           // Framing Error
assign lsr[4] = err_break;             // Break Interrupt
assign lsr[5] = tx_fifo_empty;         // THR Empty
assign lsr[6] = tx_empty;              // Transmitter Empty
assign lsr[7] = err_fifo;             // Error in FIFO

// --- MSR ---
reg [3:0] msr_delta;
reg [3:0] msr_prev;
wire [3:0] modem_in = loopback ?
    {mcr[3], mcr[2], mcr[1], mcr[0]} :  // Out2→DCD, Out1→RI, RTS→CTS, DTR→DSR
    {~dcd_pad_i, ~ri_pad_i, ~dsr_pad_i, ~cts_pad_i};

always @(posedge clk or posedge wb_rst_i) begin
    if (wb_rst_i) begin
        msr_delta <= 4'b0;
        msr_prev  <= 4'b0;
    end else begin
        // RI delta is trailing edge only (low to high of complement = high to low of RI)
        msr_delta[0] <= msr_delta[0] | (modem_in[0] != msr_prev[0]); // DCTS
        msr_delta[1] <= msr_delta[1] | (modem_in[1] != msr_prev[1]); // DDSR
        msr_delta[2] <= msr_delta[2] | (!msr_prev[2] && modem_in[2]); // TERI
        msr_delta[3] <= msr_delta[3] | (modem_in[3] != msr_prev[3]); // DDCD
        msr_prev <= modem_in;
    end
end

wire [7:0] msr = {modem_in, msr_delta};

// --- Modem outputs ---
assign rts_pad_o = loopback ? 1'b1 : ~mcr[1];
assign dtr_pad_o = loopback ? 1'b1 : ~mcr[0];

// --- Interrupt Logic ---
wire int_rls   = ier[2] && (lsr[1] || lsr[2] || lsr[3] || lsr[4]);
wire int_rda   = ier[0] && rx_trigger_reached;
wire int_timeout = ier[0] && rx_timeout;
wire int_thre  = ier[1] && tx_fifo_empty;
wire int_modem = ier[3] && (|msr_delta);

assign int_o = int_rls || int_rda || int_timeout || int_thre || int_modem;

// IIR generation
reg [7:0] iir;
always @(*) begin
    if (int_rls)
        iir = {2'b11, 2'b00, `UART_IIR_RLS};
    else if (int_rda)
        iir = {2'b11, 2'b00, `UART_IIR_RDA};
    else if (int_timeout)
        iir = {2'b11, 2'b00, `UART_IIR_TIMEOUT};
    else if (int_thre)
        iir = {2'b11, 2'b00, `UART_IIR_THRE};
    else if (int_modem)
        iir = {2'b11, 2'b00, `UART_IIR_MODEM};
    else
        iir = {2'b11, 2'b00, `UART_IIR_NONE};
end

// --- WISHBONE Bus Interface ---
wire wb_access = wb_stb_i && wb_cyc_i;

always @(posedge clk or posedge wb_rst_i) begin
    if (wb_rst_i) begin
        wb_ack_o <= 1'b0;
        wb_dat_o <= 8'd0;
        ier <= 8'h00;
        lcr <= 8'h03; // 8N1 default
        mcr <= 8'h00;
        fcr <= 8'hC0; // trigger level 14
        dll <= 8'h00;
        dlm <= 8'h00;
        tx_push_r <= 1'b0;
        tx_data_r <= 8'd0;
        rx_pop_r  <= 1'b0;
        fcr_rx_clear_pulse <= 1'b0;
        fcr_tx_clear_pulse <= 1'b0;
    end else begin
        wb_ack_o <= 1'b0;
        tx_push_r <= 1'b0;
        rx_pop_r  <= 1'b0;
        fcr_rx_clear_pulse <= 1'b0;
        fcr_tx_clear_pulse <= 1'b0;

        if (wb_access && !wb_ack_o) begin
            wb_ack_o <= 1'b1;

            if (wb_we_i) begin
                // --- WRITE ---
                case (wb_addr_i)
                    `UART_REG_RB: begin
                        if (dlab) begin
                            dll <= wb_dat_i;
                        end else begin
                            tx_data_r <= wb_dat_i;
                            tx_push_r <= 1'b1;
                        end
                    end
                    `UART_REG_IE: begin
                        if (dlab)
                            dlm <= wb_dat_i;
                        else
                            ier <= wb_dat_i & 8'h0F;
                    end
                    `UART_REG_II: begin
                        // FCR write
                        fcr <= wb_dat_i;
                        if (wb_dat_i[1]) fcr_rx_clear_pulse <= 1'b1;
                        if (wb_dat_i[2]) fcr_tx_clear_pulse <= 1'b1;
                    end
                    `UART_REG_LC: lcr <= wb_dat_i;
                    `UART_REG_MC: mcr <= wb_dat_i & 8'h1F;
                    default: ;
                endcase
            end else begin
                // --- READ ---
                case (wb_addr_i)
                    `UART_REG_RB: begin
                        if (dlab)
                            wb_dat_o <= dll;
                        else begin
                            wb_dat_o <= rx_data;
                            rx_pop_r <= 1'b1;
                        end
                    end
                    `UART_REG_IE: wb_dat_o <= dlab ? dlm : ier;
                    `UART_REG_II: wb_dat_o <= iir;
                    `UART_REG_LC: wb_dat_o <= lcr;
                    `UART_REG_MC: wb_dat_o <= mcr;
                    `UART_REG_LS: wb_dat_o <= lsr;
                    `UART_REG_MS: begin
                        wb_dat_o <= msr;
                        msr_delta <= 4'b0; // clear delta on read
                    end
                    default: wb_dat_o <= 8'h00;
                endcase
            end
        end
    end
end

endmodule
