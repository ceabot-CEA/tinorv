# TinoRV — RISC-V on EDU-CIAA-FPGA

> Diseñado en Cholila, Chubut, Patagonia Argentina 🇦🇷

## ¿Qué es TinoRV?

TinoRV es un procesador **RV32I** (RISC-V 32-bit Integer) implementado desde cero en Verilog para la FPGA iCE40-HX4K de la placa EDU-CIAA-FPGA. No es una copia — cada módulo fue diseñado estudiando la especificación RISC-V y adaptándola a las restricciones del hardware.

## Arquitectura

```
                    ┌─────────────────────────────────────┐
                    │           TinoRV SoC                │
                    │                                     │
   12 MHz ──► clk  │  ┌──────────┐   ┌──────────────┐   │
   RST ────► rst   │  │  TinoRV  │   │   Memory     │   │
                    │  │  CPU     │◄──►│  (4× BRAM)   │   │
                    │  │  2059 LC │   │              │   │
                    │  └──────────┘   └──────┬───────┘   │
                    │                        │            │
                    │  ┌──────────────┐      │            │
                    │  │ Display7seg  │◄─────┤            │
                    │  │ (PMOD-DTx2)  │      │            │
                    │  └──────────────┘      │            │
                    │                        │            │
   LEDs ◄───────────┤── io_leds              │            │
   LEDx8 ◄──────────┤── (bits 4-11)          │            │
                    └─────────────────────────────────────┘
```

### Especificaciones

| Parámetro | Valor |
|-----------|-------|
| ISA | RV32I (40 instrucciones) |
| Pipeline | Multi-cycle (3-6 ciclos por instrucción) |
| Registros | 32 × 32-bit (x0 hardwired a 0) |
| LUTs | 2059 / 7680 (26%) |
| BRAM | 4 × SB_RAM40_4K (8 total para ROM+RAM) |
| Fmax | 49 MHz (cristal 12 MHz) |
| Memoria | 1KB ROM + 1KB RAM |

### Mapa de Memoria

| Dirección | Tamaño | Descripción |
|-----------|--------|-------------|
| 0x00000000 | 1KB | ROM (2× SB_RAM40_4K) |
| 0x00000400 | 1KB | RAM (2× SB_RAM40_4K) |
| 0x10000000 | 4B | LEDs (bits 0-3 onboard, 4-11 PMOD) |
| 0x10000004 | 4B | Display 7-segmentos (bits[7:0]=valor 0-99) |
| 0x10000008 | 4B | UART TX (placeholder) |
| 0x1000000C | 4B | UART status (placeholder) |

### Máquina de Estados

```
FETCH → DECODE → EXEC ──→ WB
                 │         ↑
                 ├── MEM_RD → WB
                 └── MEM_WR → FETCH
                 
Branches se resuelven en DECODE (1 ciclo si no tomado)
Loads: FETCH → DECODE → EXEC → MEM_RD → WB (5 ciclos)
Stores: FETCH → DECODE → EXEC → MEM_WR → FETCH (4 ciclos)
```

## Instrucciones Soportadas

### R-Type (registro-registro)
`ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND`

### I-Type (inmediato-registro)
`ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI`, `LB`, `LH`, `LW`, `LBU`, `LHU`, `JALR`

### S-Type (store)
`SB`, `SH`, `SW`

### B-Type (branch)
`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`

### U-Type (upper immediate)
`LUI`, `AUIPC`

### J-Type (jump)
`JAL`

### System
`ECALL`, `EBREAK`, `FENCE` (tratados como NOP)

## Build & Flash

```bash
# Configurar PATH
export PATH="$HOME/.apio/packages/oss-cad-suite/bin:$PATH"

# Sintetizar
cd proyectos/FPGA/riscv-fpga
yosys -p "synth_ice40 -top top -json build/top.json" \
    src/top.v src/tinorv.v src/memory.v src/display7seg.v

# Place & Route
nextpnr-ice40 --hx8k --package tq144:4k \
    --json build/top.json --pcf pinout.pcf --asc build/top.asc

# Generar bitstream
icepack build/top.asc build/top.bin

# Flashear
openFPGALoader -b ice40_generic build/top.bin

# Simular (con modelo SB_RAM40_4K)
iverilog -o build/sim.vvp \
    src/top.v src/tinorv.v src/memory.v src/display7seg.v \
    src/sb_ram40_4k_sim.v test/tinorv_counter_tb.v
vvp build/sim.vvp
```

## Demo Program

El ROM incluye un programa que cuenta 0→9 en el display de 7-segmentos:

```asm
# TinoRV Demo: Counter 0-9 on 7-segment display
LUI   x10, 0x10000       ; x10 = 0x10000000 (I/O base)
ADDI  x1, x0, 0          ; x1 = tens = 0
ADDI  x2, x0, 0          ; x2 = ones = 0
loop:
  SW    x2, 4(x10)        ; 7-seg = ones value
  ADDI  x5, x0, 200       ; delay counter
delay:
  ADDI  x5, x5, -1
  BNE   x5, x0, delay
  ADDI  x2, x2, 1         ; ones++
  ADDI  x6, x0, 10
  BNE   x2, x6, loop      ; if ones < 10
  ADDI  x1, x1, 1         ; tens++
  ADDI  x6, x0, 10
  BNE   x1, x6, 2         ; if tens < 10
  ADDI  x1, x0, 0         ; reset
  JAL   x0, loop
```

## Pin Mapping

| Señal | Pin | Función |
|-------|-----|---------|
| clk | 94 | 12 MHz oscillator |
| reset_n | 37 | Reset activo-bajo |
| LED0-3 | 1-4 | LEDs onboard (activo-bajo) |
| led0-7 | 16,15,12,11,10,9,8,7 | PMOD-LEDx8 en J5 |
| seg_a-g | 18,22,21,19,23,24,20 | PMOD-DTx2 en J6 |
| sel | 17 | Selección de dígito DTx2 |

## Decisiones de Diseño

### ¿Por qué multi-cycle y no pipeline?

El HX4K tiene ~7680 LUTs. Un pipeline de 5 etapas con forwarding y hazard detection consumiría fácilmente 3000+ LUTs solo en lógica de control. El diseño multi-cycle usa ~2000 LUTs y deja espacio para periféricos.

### ¿Por qué SB_RAM40_4K directas en vez de reg arrays?

Yosys no puede mapear arrays de registros de 32 bits a SB_RAM40_4K automáticamente cuando hay byte-level write strobes. Usando las primitivas directamente evitamos este problema y garantizamos que ROM y RAM ocupen BRAM en vez de LUTs distribuidos.

### ¿Por qué BCD lookup en vez de división?

El operador `%` en Verilog sintetiza a un divisor entero, que consume cientos de LUTs. Una tabla de lookup de 100 entradas es más eficiente en un FPGA pequeño.

## Lecciones Aprendidas

1. **SB_RAM40_4K**: No soporta byte-level write strobes (WE de 4 bits solo como 0000 o 1111). Para SW funciona, pero SB/SH requieren lógica extra.
2. **Yosys + iCE40**: Los atributos `(* ram_style="block" *)` no siempre funcionan. Las primitivas SB_RAM40_4K son más confiables.
3. **INIT format**: Cada INIT_x es 256 bits = 16 palabras de 16 bits, LSB primero. La codificación es little-endian.
4. **DISPLAY PMOD-DTx2**: Ánodo común (0=ON), SEL=0→decenas, SEL=1→unidades.
5. **Reset pin 37**: Activo-bajo. Si no está conectado o está LOW, la FPGA queda en reset perpetuo.
6. **iverilog**: No tiene SB_RAM40_4K. Se necesita un modelo de simulación separado (`sb_ram40_4k_sim.v`).

## Próximos Pasos

- [ ] UART TX para debug y terminal
- [ ] UART RX para carga de programas
- [ ] Toolchain C (gcc riscv32) y runtime mínimo
- [ ] Más test coverage (JAL, JALR, shifts variables, loads/stores con sign extension)
- [ ] Timer/Counter periférico (mtime)
- [ ] Soporte de interrupciones (CSR mstatus, mepc, mtvec)
- [ ] SDRAM controller para más memoria

---

*Proyecto educativo — diseñado para aprender RISC-V y FPGA al mismo tiempo.*