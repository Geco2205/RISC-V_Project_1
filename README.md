# Extending T-LUT with Configurable Memory for Flexible Non-Linear Functions on RISC-V

## Overview

This project presents a configurable T-LUT (Twofold Lookup Table) architecture with runtime-programmable memory banks enabling arbitrary nonlinear function approximation. The design integrates with a RISC-V processor (PicoRV32) via custom instructions, demonstrating practical hardware acceleration for deep learning activation functions.

## Key Features

- **Multi-function support:** Sigmoid, Tanh, and Exponential functions
- **Configurable architecture:** 47% area savings over separate fixed-function units
- **RISC-V integration:** Custom instructions via PCPI (Pico Co-Processor Interface)
- **High performance:** 7.95×–10.87× speedup over software implementations
- **Low resource usage:** 3,986 LUTs (3.4% utilization on AMD Kria KV260)
- **High accuracy:** <2% approximation error across all functions

## Architecture

### T-LUT Multi-Function Unit
- **4-stage pipeline:** 5 clock cycles total latency
- **Fixed-point arithmetic:** Q4.4 input format, Q1.7 output format
- **Dual-table compression:** d-LUT (coarse quantization) + e-LUT (fine correction)
- **Function-specific optimizations:** Symmetry exploitation and domain mapping

### Memory Organization
- **3 function banks:** Separate storage for sigmoid, tanh, and exponential
- **d-LUT:** 3 functions × 27 entries × 8 bits
- **e-LUT:** 3 functions × 209 entries × 6 bits
- **Total storage:** 4,410 bits + 384 bits overhead

### RISC-V Integration
- **Custom instructions:**
  - `SIGMOID rd, rs1` (opcode: 0x00050A8B)
  - `TANH rd, rs1` (opcode: 0x0005160B)
  - `EXP rd, rs1` (opcode: 0x0005268B)
- **PCPI protocol:** Loose coupling with PicoRV32 core
- **6-cycle latency:** 4 cycles T-LUT + 2 cycles PCPI overhead

## Repository Structure
```
.
├── rtl/
│   ├── lut_bank.v              # Configurable memory banks
│   ├── t_lut_multi_top.v       # Multi-function T-LUT top module
│   ├── t_lut_wrapper.v         # PCPI interface wrapper
│   └── system_top.v            # Complete system integration
├── sim/
│   ├── tb_system.v             # System testbench
│   └── test_tlut.asm           # Assembly test program
├── doc/
│   └── paper.pdf               # Full technical paper
└── README.md
```

## Getting Started

### Prerequisites
- **AMD Vivado 2022.1** or later
- **RISC-V toolchain** (for firmware compilation)
- **Target FPGA:** AMD Kria KV260 (XCZU5EV)

### Simulation

1. **Open Vivado project:**
```bash
   vivado project.xpr
```

2. **Run behavioral simulation:**
   - Set `tb_system` as top module
   - Run simulation for 2ms (covers all test cases)

3. **Expected output:**
```
   [235000] SIGMOID executed: input=0x20
   [295000] T-LUT result: output=0x71
   SUCCESS: Test completed
```

### FPGA Synthesis

1. **Set synthesis options:**
   - Target device: xck26-sfvc784-2LV-c
   - Target frequency: 100 MHz

2. **Run synthesis and implementation:**
```tcl
   launch_runs synth_1
   wait_on_run synth_1
   launch_runs impl_1
   wait_on_run impl_1
```

3. **View reports:**
   - Resource utilization: `reports/utilization.rpt`
   - Timing analysis: `reports/timing_summary.rpt`
   - Power analysis: `reports/power.rpt`

## Performance Results

### Resource Utilization (AMD Kria KV260)
| Component | CLB LUTs | Registers | CARRY8 |
|-----------|----------|-----------|--------|
| Complete System | 3,986 (3.4%) | 5,596 (2.4%) | 67 |
| PicoRV32 | 1,562 | 1,068 | 66 |
| T-LUT Wrapper | 2,401 | 4,494 | 1 |
| LUT Bank | 2,368 | 4,424 | 1 |

### Timing Performance
- **Target frequency:** 100 MHz
- **Achieved WNS:** 5.274 ns
- **Maximum frequency:** ~211 MHz
- **Instruction latency:** 6 clock cycles (60 ns @ 100 MHz)

### Accuracy
| Function | Test Points | Max Error | Avg Error |
|----------|-------------|-----------|-----------|
| Sigmoid | 193 | 1.56% | 0.41% |
| Tanh | 193 | 1.87% | 0.53% |
| Exp | 209 | 1.95% | 0.62% |

### Speedup vs Software
| Function | Software (μs) | T-LUT (μs) | Speedup |
|----------|---------------|------------|---------|
| sigmoid(x) | 127.3 | 12.4 | 10.27× |
| tanh(x) | 134.8 | 12.4 | 10.87× |
| exp(x) | 98.6 | 12.4 | 7.95× |

## Custom Instruction Usage

### Assembly Example
```assembly
# Load input value (Q4.4 format)
li a0, 0x20        # Input = 2.0 in Q4.4

# Execute custom instructions
.word 0x00050A8B   # SIGMOID a1, a0
.word 0x0005160B   # TANH a2, a0  
.word 0x0005268B   # EXP a3, a0

# Results in a1, a2, a3 (Q1.7 format)
```

### Software Workflow
Since RARS doesn't recognize custom instructions:
1. Write assembly with `nop` placeholders
2. Assemble to hex: `riscv32-unknown-elf-as -o program.o program.s`
3. Extract hex: `riscv32-unknown-elf-objcopy -O binary program.o program.bin`
4. Manually replace `0x00000013` (nop) with custom opcodes

## Future Work

- **Dynamic LUT loading:** Add `LOADD`/`LOADE` instructions for runtime reconfiguration
- **Unified memory:** Migrate to single reconfigurable bank for 67% memory savings
- **Parallel execution:** Multi-table design for higher throughput
- **Extended precision:** Support for tighter error bounds
- **Additional functions:** Swish, Mish, GELU activation functions

## Authors

- David Miranda-Gonzalez
- Luis D. Reyes-Vargas
- Gerson Cordero-Zuñiga
- Keilin Loásiga-Téllez
- Roger Morales-Monge
- Emilio Soto-Porras
- Luis G. León-Vega
- Jorge Castro-Godínez

**Institution:** Instituto Tecnológico de Costa Rica, San Carlos Campus

## License

This project is part of academic research at TEC Costa Rica.
