# Five-stage RV32I load-use mitigation prototype

Phase I M.Tech dissertation prototype. This project adapts an existing five-stage RV32I core and compares its conventional load-use stall with an early-address and load-data bypass path inspired by Kumar and Ray’s paper. The baseline RTL was reused; Gemini assisted with generating the load-use RTL, which Adarsh integrated and tested.

## Module hierarchy

Both RTL versions are currently single-file builds. This is a map of modules, not a list of separate source files.

```text
Pipeline_top
├── fetch_cycle          Program counter, instruction fetch, and IF/ID state
├── decode_cycle         Decode, register file, immediate, and early LW address
├── execute_cycle        Operand forwarding, ALU, and branch decision
├── memory_cycle         Data memory and early load-data path
├── write_back_cycle     Result selection for register writeback
└── hazard_unit          Forwarding, load-use stalls, and mitigation controls
```

## Seven-instruction demo

```asm
addi x3, x0, 4
addi x6, x0, 2
sw   x3, 0(x6)
add  x3, x3, x8
lw   x3, 0(x6)
addi x3, x3, 8
add  x3, x3, x8
```

Both screenshots show the same sequence. At 65 ns, the baseline asserts `StallF` and `FlushE`, while the modified version asserts `LW_Mitigate` without asserting `StallF`. The dependent `ADDI` reaches EX at 85 ns in the baseline and 75 ns in the modified version. These are results for this simulation sequence, not a claim that all load-use hazards are stall-free.

**Baseline**

![Baseline timeline](results/baseline-timeline.png)

**LW-mitigated**

![Modified timeline](results/lw-mitigated-timeline.png)

[Baseline Vivado waveform](results/baseline-waveform.png) | [LW-mitigated Vivado waveform](results/lw-mitigated-waveform.png)

## Results

| Metric | Baseline | LW-mitigated | Change |
| --- | ---: | ---: | ---: |
| Simulated cycles for this test | 12 | 11 | −8.33% |
| Genus estimated total area (µm²) | 43,074.16 | 47,769.35 | +10.90% |
| Genus estimated total power at 100 MHz (mW) | 3.009 | 3.157 | +4.91% |

The ASIC figures are 45 nm synthesis estimates, not silicon measurements. The Vivado simulation and the Genus synthesis are separate evaluations.

## Reference and release checks

- Kumar and Ray, [Micro-Architecture of LW Driven Bubble-Free Five-Stage Pipelined RISC-V Processor Core](https://xplorestaging.ieee.org/document/11240208).
- Add the source repository and its license before distributing reused RTL.
- Confirm the exact simulation project and initialization before publishing run instructions. In particular, the examples as shown use address 2 for `LW` and `SW`; the demo alone does not establish architectural misalignment behavior.
