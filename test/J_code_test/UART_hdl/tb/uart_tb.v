// uart_tb.v — UART16550 Testbench with assertions
`timescale 1ns/1ps

module uart_tb;

// Clock: 50 MHz (20ns period)
reg clk;
initial clk = 0;
always #10 clk = ~clk;

// Signals
reg        rst;
reg  [2:0] wb_addr;
reg  [7:0] wb_dat_i;
wire [7:0] wb_dat_o;
reg        wb_we, wb_stb, wb_cyc;
wire       wb_ack;
wire       int_o;
wire       stx_pad;
reg        srx_pad;
wire       rts_pad, dtr_pad;
reg        cts_pad, dsr_pad, ri_pad, dcd_pad;

// DUT
uart_top dut (
    .clk(clk), .wb_rst_i(rst),
    .wb_addr_i(wb_addr), .wb_dat_i(wb_dat_i), .wb_dat_o(wb_dat_o),
    .wb_we_i(wb_we), .wb_stb_i(wb_stb), .wb_cyc_i(wb_cyc), .wb_ack_o(wb_ack),
    .int_o(int_o), .stx_pad_o(stx_pad), .srx_pad_i(srx_pad),
    .rts_pad_o(rts_pad), .dtr_pad_o(dtr_pad),
    .cts_pad_i(cts_pad), .dsr_pad_i(dsr_pad), .ri_pad_i(ri_pad), .dcd_pad_i(dcd_pad)
);

// Include bus driver tasks
`include "uart_bus_driver.vh"

// Test parameters
localparam DIVISOR = 16'd27;  // 50MHz / (16 * 27) ≈ 115740 baud
localparam BAUD_TICKS = DIVISOR * 16; // clock cycles per bit

reg [7:0] read_data;
integer test_num;
integer i;
integer errors;

// Capture TX output
reg [7:0] tx_captured;
task capture_tx_byte;
    output [7:0] captured;
    integer j;
    begin
        // Wait for start bit (falling edge on stx_pad)
        @(negedge stx_pad);
        // Wait to middle of start bit
        repeat(BAUD_TICKS / 2) @(posedge clk);
        // Sample 8 data bits
        for (j = 0; j < 8; j = j + 1) begin
            repeat(BAUD_TICKS) @(posedge clk);
            captured[j] = stx_pad;
        end
        // Wait through stop bit
        repeat(BAUD_TICKS) @(posedge clk);
    end
endtask

// === MAIN TEST SEQUENCE ===
initial begin
    $dumpfile("uart_tb.vcd");
    $dumpvars(0, uart_tb);

    errors = 0;
    rst = 1; wb_stb = 0; wb_cyc = 0; wb_we = 0;
    wb_addr = 0; wb_dat_i = 0;
    srx_pad = 1; cts_pad = 1; dsr_pad = 1; ri_pad = 1; dcd_pad = 1;

    repeat(20) @(posedge clk);
    rst = 0;
    repeat(5) @(posedge clk);

    // =========================================================
    // TEST 1: Reset values
    // =========================================================
    test_num = 1;
    $display("[TEST %0d] Reset register values...", test_num);

    wb_read(3'd3, read_data); // LCR
    assert_eq(read_data, 8'h03, "LCR reset value");

    wb_read(3'd1, read_data); // IER
    assert_eq(read_data, 8'h00, "IER reset value");

    wb_read(3'd5, read_data); // LSR
    // After reset: TX empty (bits 5,6 = 1), no data ready
    assert_eq(read_data[6:5], 2'b11, "LSR TX empty after reset");
    assert_eq(read_data[0], 1'b0, "LSR no data ready after reset");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 2: Set baud rate via Divisor Latch
    // =========================================================
    test_num = 2;
    $display("[TEST %0d] Baud rate configuration...", test_num);

    // Set DLAB=1
    wb_write(3'd3, 8'h83); // LCR: 8N1 + DLAB
    // Write DLM first, then DLL
    wb_write(3'd1, DIVISOR[15:8]); // DLM
    wb_write(3'd0, DIVISOR[7:0]);  // DLL
    // Clear DLAB
    wb_write(3'd3, 8'h03); // LCR: 8N1

    // Verify DL readback
    wb_write(3'd3, 8'h83); // DLAB=1
    wb_read(3'd0, read_data);
    assert_eq(read_data, DIVISOR[7:0], "DLL readback");
    wb_read(3'd1, read_data);
    assert_eq(read_data, DIVISOR[15:8], "DLM readback");
    wb_write(3'd3, 8'h03); // DLAB=0

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 3: Loopback TX → RX
    // =========================================================
    test_num = 3;
    $display("[TEST %0d] Loopback mode...", test_num);

    // Enable loopback
    wb_write(3'd4, 8'h10); // MCR: loopback=1

    // Send a byte
    wb_write(3'd0, 8'hA5); // Write THR

    // Wait for transmission + reception (full character time)
    // 8N1 = 10 bits, each bit = DIVISOR*16 clocks, plus margin for RX sampling
    repeat(BAUD_TICKS * 22) @(posedge clk);

    // Check LSR data ready
    wb_read(3'd5, read_data);
    assert_eq(read_data[0], 1'b1, "LSR Data Ready after loopback");

    // Read received data
    wb_read(3'd0, read_data);
    assert_eq(read_data, 8'hA5, "Loopback data match");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 4: Multiple bytes through loopback
    // =========================================================
    test_num = 4;
    $display("[TEST %0d] Multiple bytes loopback...", test_num);

    for (i = 0; i < 4; i = i + 1) begin
        wb_write(3'd0, i[7:0] + 8'h30);
    end

    // Wait for all to transmit and loop back
    repeat(BAUD_TICKS * 22 * 4) @(posedge clk);

    for (i = 0; i < 4; i = i + 1) begin
        wb_read(3'd0, read_data);
        assert_eq(read_data, i[7:0] + 8'h30, "Multi-byte loopback");
    end

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 5: TX FIFO full detection
    // =========================================================
    test_num = 5;
    $display("[TEST %0d] TX FIFO full...", test_num);

    // Disable loopback for this test
    wb_write(3'd4, 8'h00);

    // Fill TX FIFO (16 bytes)
    for (i = 0; i < 16; i = i + 1) begin
        wb_write(3'd0, i[7:0]);
    end

    // LSR[5] (THRE) should be 0 now (FIFO not empty)
    wb_read(3'd5, read_data);
    assert_eq(read_data[5], 1'b0, "LSR THRE=0 when FIFO has data");

    // Wait for all bytes to transmit
    repeat(BAUD_TICKS * 22 * 17) @(posedge clk);

    // Now FIFO should be empty
    wb_read(3'd5, read_data);
    assert_eq(read_data[5], 1'b1, "LSR THRE=1 after TX complete");
    assert_eq(read_data[6], 1'b1, "LSR TEMT=1 after TX complete");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 6: Interrupt - THRE
    // =========================================================
    test_num = 6;
    $display("[TEST %0d] THRE Interrupt...", test_num);

    // Enable THRE interrupt
    wb_write(3'd1, 8'h02); // IER[1]=1

    // TX FIFO is empty, so THRE interrupt should fire
    repeat(5) @(posedge clk);
    assert_eq(int_o, 1'b1, "INT_O asserted for THRE");

    // Read IIR to check and clear
    wb_read(3'd2, read_data);
    assert_eq(read_data[3:0], 4'b0010, "IIR shows THRE");

    // Disable interrupt
    wb_write(3'd1, 8'h00);
    repeat(5) @(posedge clk);
    assert_eq(int_o, 1'b0, "INT_O deasserted after IER clear");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 7: External RX (send serial data to SRX_PAD_I)
    // =========================================================
    test_num = 7;
    $display("[TEST %0d] External serial receive...", test_num);

    // Make sure loopback is off
    wb_write(3'd4, 8'h00);

    // Send 0x55 serially
    send_serial_byte(8'h55, BAUD_TICKS);

    // Wait a bit for FIFO push
    repeat(BAUD_TICKS * 2) @(posedge clk);

    // Check data ready
    wb_read(3'd5, read_data);
    assert_eq(read_data[0], 1'b1, "LSR DR=1 after serial RX");

    // Read data
    wb_read(3'd0, read_data);
    assert_eq(read_data, 8'h55, "RX data = 0x55");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 8: Framing error detection
    // =========================================================
    test_num = 8;
    $display("[TEST %0d] Framing error detection...", test_num);

    // Send byte with bad stop bit (stop=0)
    fork
        begin
            // Start bit
            srx_pad = 1'b0;
            repeat(BAUD_TICKS) @(posedge clk);
            // 8 data bits (send 0xAA)
            srx_pad = 0; repeat(BAUD_TICKS) @(posedge clk); // bit0
            srx_pad = 1; repeat(BAUD_TICKS) @(posedge clk); // bit1
            srx_pad = 0; repeat(BAUD_TICKS) @(posedge clk); // bit2
            srx_pad = 1; repeat(BAUD_TICKS) @(posedge clk); // bit3
            srx_pad = 0; repeat(BAUD_TICKS) @(posedge clk); // bit4
            srx_pad = 1; repeat(BAUD_TICKS) @(posedge clk); // bit5
            srx_pad = 0; repeat(BAUD_TICKS) @(posedge clk); // bit6
            srx_pad = 1; repeat(BAUD_TICKS) @(posedge clk); // bit7
            // BAD stop bit (should be 1, we send 0)
            srx_pad = 1'b0;
            repeat(BAUD_TICKS) @(posedge clk);
            srx_pad = 1'b1; // return to idle
        end
    join

    repeat(BAUD_TICKS * 2) @(posedge clk);

    // Check LSR for framing error
    wb_read(3'd5, read_data);
    assert_eq(read_data[3], 1'b1, "LSR FE=1 framing error");

    // Read data to clear
    wb_read(3'd0, read_data);

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 9: Modem loopback signals
    // =========================================================
    test_num = 9;
    $display("[TEST %0d] Modem loopback...", test_num);

    // Enable loopback + set DTR and RTS
    wb_write(3'd4, 8'h13); // loopback=1, RTS=1, DTR=1

    repeat(5) @(posedge clk);

    // In loopback: DTR→DSR, RTS→CTS
    wb_read(3'd6, read_data); // MSR
    assert_eq(read_data[4], 1'b1, "MSR CTS=1 (from RTS in loopback)");
    assert_eq(read_data[5], 1'b1, "MSR DSR=1 (from DTR in loopback)");

    wb_write(3'd4, 8'h10); // loopback only, clear RTS/DTR
    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // TEST 10: FIFO clear
    // =========================================================
    test_num = 10;
    $display("[TEST %0d] FIFO clear...", test_num);

    // Enable loopback, send some data
    wb_write(3'd4, 8'h10);
    wb_write(3'd0, 8'hFF);
    wb_write(3'd0, 8'hFE);

    repeat(BAUD_TICKS * 22 * 2) @(posedge clk);

    // Verify data is in RX FIFO
    wb_read(3'd5, read_data);
    assert_eq(read_data[0], 1'b1, "Data in RX FIFO before clear");

    // Clear RX FIFO
    wb_write(3'd2, 8'h02); // FCR: clear RX FIFO

    repeat(5) @(posedge clk);

    // Verify FIFO is empty
    wb_read(3'd5, read_data);
    assert_eq(read_data[0], 1'b0, "RX FIFO empty after clear");

    $display("[TEST %0d] PASSED", test_num);

    // =========================================================
    // DONE
    // =========================================================
    $display("");
    $display("==========================================");
    if (errors == 0)
        $display("  ALL TESTS PASSED (%0d tests)", test_num);
    else
        $display("  FAILED: %0d errors", errors);
    $display("==========================================");
    $finish;
end

// Timeout watchdog
initial begin
    #100_000_000; // 100ms
    $display("[TIMEOUT] Simulation exceeded maximum time!");
    $finish;
end

// === Assertion helper ===
task assert_eq;
    input [7:0] actual;
    input [7:0] expected;
    input [255:0] msg;
    begin
        if (actual !== expected) begin
            $display("[FAIL] Test %0d: %0s -- got 0x%02h, expected 0x%02h", test_num, msg, actual, expected);
            errors = errors + 1;
            $finish;
        end
    end
endtask

endmodule
