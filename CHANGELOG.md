# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0/).

## [0.1.0] - 2026-04-26

### Added
- TinoRV CPU core: RV32I multi-cycle processor (40 instructions)
- 1KB ROM (2× SB_RAM40_4K) + 1KB RAM (2× SB_RAM40_4K)
- Memory-mapped I/O: LEDs, 7-segment display, UART placeholders
- Display7seg module for PMOD-DTx2 (BCD lookup table)
- Top-level SoC integration (top.v)
- Pin constraint file for EDU-CIAA-FPGA (pinout.pcf)
- Demo program: counter 0-9 on 7-segment display
- Testbenches: counter, full ISA, load/store, basic
- SB_RAM40_4K simulation model for iverilog
- Successful synthesis: 2059 LUTs, 8 BRAM, Fmax 49 MHz
- Flashed and running on hardware ✅

[0.1.0]: https://github.com/ceabot-CEA/tinorv/releases/tag/v0.1.0