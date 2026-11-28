# UART Controller (Verilog)
UART transmitter and receiver (8N1) with a loopback testbench, written in Verilog.
## Features
- 1 start bit, 8 data bits, 1 stop bit, no parity
- Parameterized baud rate using `CLKS_PER_BIT`
- 2-flop synchronizer on the RX input
- Mid-bit sampling in the receiver
- Framing error flag
## Design
- `uart_tx`: FSM with IDLE, START, DATA, STOP states
- `uart_rx`: FSM with IDLE, START, DATA, STOP states
- `uart_top`: TX output connected to RX input (loopback)
-  For a 50 MHz clock and 9600 baud, set `CLKS_PER_BIT = 5208`.
-  The simulation uses 16 for faster runs.
## Simulation
- Tools: Icarus Verilog, EDA Playground, EPWave
- Test bytes: 0x55, 0xA3, 0xFF, 0x00, 0xAA, 0x01, 0x80, 0x0F, 0xF0, 0x3C
- Result: 10 / 10 passed
### Waveform
![Waveform](waveform%20.png)
### Log
![Log](log%20.png)
## Synthesis
- Tool: Yosys 0.37 (EDA Playground)
- Top module: `uart_top` (`CLKS_PER_BIT = 16`)
- Total cells: 440 (68 flip-flops)
- `uart_tx`: 161 cells, `uart_rx`: 279 cells

![Yosys](yosys.png)
## Files
- `uart.v`: UART TX, RX and top module
- `tb.v`: self-checking testbench
- `run.ys`: Yosys synthesis script
- `stat.txt`: Yosys synthesis report
