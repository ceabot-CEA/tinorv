# TinoRV

[![ISA](https://img.shields.io/badge/ISA-RV32I-blue)](https://riscv.org/)
[![FPGA](https://img.shields.io/badge/FPGA-iCE40--HX4K-green)](https://www.latticesemi.com/Products/FPGAandCPLD/iCE40)
[![Board](https://img.shields.io/badge/Board-EDU--CIAA--FPGA-orange)](https://www.ciaa-fpga.com.ar/)
[![License](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)

A minimal **RV32I** (RISC-V 32-bit Integer) processor implemented from scratch in Verilog for the iCE40-HX4K FPGA on the EDU-CIAA-FPGA board.

> Designed in Cholila, Chubut, Patagonia Argentina 🇦🇷

## Features

- **RV32I** — 40 instructions (full base integer set)
- **Multi-cycle** architecture (3-6 cycles per instruction)
- **2059 LUTs** (26% of HX4K) — leaves room for peripherals
- **1KB ROM + 1KB RAM** using 4× SB_RAM40_4K block RAM
- **Memory-mapped I/O**: LEDs, 7-segment display, UART placeholders
- **Fmax**: 49 MHz (runs on 12 MHz crystal)

## Memory Map

| Address     | Size | Description              |
|-------------|------|--------------------------|
| 0x00000000  | 1KB  | ROM                      |
| 0x00000400  | 1KB  | RAM                      |
| 0x10000000  | 4B   | LEDs (onboard + PMOD)    |
| 0x10000004  | 4B   | 7-segment display        |
| 0x10000008  | 4B   | UART TX (placeholder)    |
| 0x1000000C  | 4B   | UART status (placeholder)|

## Quick Start

```bash
# Install tools
pip install apio
apio install oss-cad-suite
export PATH="$HOME/.apio/packages/oss-cad-suite/bin:$PATH"

# Build
make synth

# Flash
make flash

# Simulate
make sim
```

## Project Structure

```
riscv-fpga/
├── src/
│   ├── top.v              # Top-level SoC
│   ├── tinorv.v           # CPU core
│   ├── memory.v           # ROM + RAM (SB_RAM40_4K)
│   ├── display7seg.v      # 7-segment driver (PMOD-DTx2)
│   ├── uart_tx.v          # UART TX (WIP)
│   ├── uart_rx.v          # UART RX (WIP)
│   └── sb_ram40_4k_sim.v # Simulation model for iverilog
├── test/
│   ├── tinorv_counter_tb.v
│   ├── tinorv_full_tb.v
│   ├── tinorv_ls_tb.v
│   └── tinorv_tb.v
├── pinout.pcf             # Pin constraints
├── Makefile
└── README.md
```

## Roadmap

- [ ] UART TX/RX for debug and program loading
- [ ] C toolchain (gcc riscv32) and minimal runtime
- [ ] Timer/Counter peripheral (mtime)
- [ ] Interrupt support (CSR mstatus, mepc, mtvec)
- [ ] SDRAM controller for expanded memory

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.

## Acknowledgments

- [RISC-V International](https://riscv.org/) for the open ISA specification
- [EDU-CIAA-FPGA](https://www.ciaa-fpga.com.ar/) project
- [Yosys](https://yosyshq.net/yosys/) + [nextpnr](https://github.com/YosysHQ/nextpnr) + [IceStorm](http://www.clifford.at/icestorm/) — open-source FPGA toolchain