// uart_baud_gen.v — Baud rate generator (produces 16x baud tick)
module uart_baud_gen (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] divisor,  // DL value (DLM:DLL)
    input  wire        dl_valid, // DL has been written (non-zero)
    output reg         baud_tick
);

reg [15:0] counter;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        counter   <= 16'd0;
        baud_tick <= 1'b0;
    end else if (!dl_valid || divisor == 16'd0) begin
        counter   <= 16'd0;
        baud_tick <= 1'b0;
    end else begin
        if (counter == divisor - 1) begin
            counter   <= 16'd0;
            baud_tick <= 1'b1;
        end else begin
            counter   <= counter + 1;
            baud_tick <= 1'b0;
        end
    end
end

endmodule
