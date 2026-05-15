// uart_fifo.v — Generic synchronous FIFO (16-deep, 8-bit + 3-bit error flags)
module uart_fifo #(
    parameter DATA_W = 8,
    parameter DEPTH  = 16,
    parameter ADDR_W = 4
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             clear,
    input  wire             push,
    input  wire             pop,
    input  wire [DATA_W-1:0] din,
    output wire [DATA_W-1:0] dout,
    output wire             full,
    output wire             empty,
    output reg  [ADDR_W:0]  count
);

reg [DATA_W-1:0] mem [0:DEPTH-1];
reg [ADDR_W-1:0] wr_ptr, rd_ptr;

assign dout  = mem[rd_ptr];
assign full  = (count == DEPTH);
assign empty = (count == 0);

always @(posedge clk or posedge rst) begin
    if (rst || clear) begin
        wr_ptr <= 0;
        rd_ptr <= 0;
        count  <= 0;
    end else begin
        case ({push && !full, pop && !empty})
            2'b10: begin
                mem[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 1;
                count  <= count + 1;
            end
            2'b01: begin
                rd_ptr <= rd_ptr + 1;
                count  <= count - 1;
            end
            2'b11: begin
                mem[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 1;
                rd_ptr <= rd_ptr + 1;
            end
            default: ;
        endcase
    end
end

endmodule
