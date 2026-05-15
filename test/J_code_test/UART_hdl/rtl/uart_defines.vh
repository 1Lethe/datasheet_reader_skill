// uart_defines.vh — UART16550 参数与地址定义
`ifndef UART_DEFINES_VH
`define UART_DEFINES_VH

// Register addresses (3-bit, 8-bit bus mode)
`define UART_REG_RB  3'd0  // Receiver Buffer (R) / Transmitter Holding (W) / DLL (DLAB=1)
`define UART_REG_IE  3'd1  // Interrupt Enable (RW) / DLM (DLAB=1)
`define UART_REG_II  3'd2  // Interrupt Ident (R) / FIFO Control (W)
`define UART_REG_LC  3'd3  // Line Control (RW)
`define UART_REG_MC  3'd4  // Modem Control (W)
`define UART_REG_LS  3'd5  // Line Status (R)
`define UART_REG_MS  3'd6  // Modem Status (R)

// FIFO depth
`define UART_FIFO_DEPTH    16
`define UART_FIFO_ADDR_W   4

// FIFO trigger levels
`define UART_FIFO_TRIG_1   2'b00
`define UART_FIFO_TRIG_4   2'b01
`define UART_FIFO_TRIG_8   2'b10
`define UART_FIFO_TRIG_14  2'b11

// IIR interrupt IDs
`define UART_IIR_NONE      4'b0001  // No interrupt
`define UART_IIR_RLS       4'b0110  // Receiver Line Status
`define UART_IIR_RDA       4'b0100  // Receiver Data Available
`define UART_IIR_TIMEOUT   4'b1100  // Character Timeout
`define UART_IIR_THRE      4'b0010  // Transmitter Holding Reg Empty
`define UART_IIR_MODEM     4'b0000  // Modem Status

`endif
