// uart_bus_driver.vh — WISHBONE bus access tasks for testbench

task wb_write;
    input [2:0] addr;
    input [7:0] data;
    begin
        @(posedge clk);
        wb_addr  <= addr;
        wb_dat_i <= data;
        wb_we    <= 1'b1;
        wb_stb   <= 1'b1;
        wb_cyc   <= 1'b1;
        @(posedge clk);
        while (!wb_ack) @(posedge clk);
        wb_stb <= 1'b0;
        wb_cyc <= 1'b0;
        wb_we  <= 1'b0;
        @(posedge clk);
    end
endtask

task wb_read;
    input  [2:0] addr;
    output [7:0] data;
    begin
        @(posedge clk);
        wb_addr <= addr;
        wb_we   <= 1'b0;
        wb_stb  <= 1'b1;
        wb_cyc  <= 1'b1;
        @(posedge clk);
        while (!wb_ack) @(posedge clk);
        data = wb_dat_o;
        wb_stb <= 1'b0;
        wb_cyc <= 1'b0;
        @(posedge clk);
    end
endtask

// Send a serial byte on srx_pad (simulates external transmitter)
task send_serial_byte;
    input [7:0] data;
    input integer baud_ticks; // = divisor * 16
    integer i;
    begin
        // Start bit
        srx_pad = 1'b0;
        repeat(baud_ticks) @(posedge clk);
        // Data bits (LSB first, 8 bits assumed)
        for (i = 0; i < 8; i = i + 1) begin
            srx_pad = data[i];
            repeat(baud_ticks) @(posedge clk);
        end
        // Stop bit
        srx_pad = 1'b1;
        repeat(baud_ticks) @(posedge clk);
    end
endtask
