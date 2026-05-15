# UART16550 仿真脚本

## Icarus Verilog (推荐)

```bash
cd E:\AI-workbench\datasheet_skill_design\code\UART_hdl
iverilog -g2012 -I rtl -o sim/uart_sim rtl/uart_defines.vh rtl/uart_fifo.v rtl/uart_baud_gen.v rtl/uart_transmitter.v rtl/uart_receiver.v rtl/uart_top.v tb/uart_tb.v
cd sim
vvp uart_sim
```

## ModelSim / Questa

```tcl
vlib work
vlog +incdir+rtl rtl/*.v tb/*.v
vsim -c uart_tb -do "run -all; quit"
```

## VCS

```bash
vcs -sverilog +incdir+rtl rtl/*.v tb/*.v -o sim/uart_sim
./sim/uart_sim
```

## 预期输出

```
[TEST 1] Reset register values...
[TEST 1] PASSED
[TEST 2] Baud rate configuration...
[TEST 2] PASSED
[TEST 3] Loopback mode...
[TEST 3] PASSED
...
==========================================
  ALL TESTS PASSED (10 tests)
==========================================
```

如果任何断言失败，仿真会立即打印错误信息并终止。
