# Five-stage RV32I load-use mitigation prototype

Phase I M.Tech dissertation prototype. This project adapts an existing five-stage RV32I core and compares its conventional load-use stall with an early-address and load-data bypass path inspired by Kumar and Ray’s paper. The baseline RTL was reused; Gemini assisted with generating the load-use RTL, which Adarsh integrated and tested.

## Module hierarchy

The [baseline](rtl/baseline/risc_v_bl.v) and [LW-mitigated RTL](rtl/lw-mitigated/risc_v_lw.v) are separate single-file builds. Both define `Pipeline_top`; do not compile them together. The map below shows modules, not separate source files.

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

### Vivado waveforms

**Baseline**

![Baseline Vivado waveform](results/baseline-waveform.png)

**LW-mitigated**

![LW-mitigated Vivado waveform](results/lw-mitigated-waveform.png)

## Simulation files

- Shared instruction image: [`sim/memfile.hex`](sim/memfile.hex).
- Baseline: use [`sim/tb_baseline.v`](sim/tb_baseline.v) with `rtl/baseline/risc_v_bl.v`. The testbench connects the archived baseline's external instruction ports to the shared memory image. The [original baseline testbench](sim/original/tb_baseline.v) is kept for reference and should not be compiled alongside the adapted copy.
- LW-mitigated: use [`sim/tb_lw_mitigated.v`](sim/tb_lw_mitigated.v) with `rtl/lw-mitigated/risc_v_lw.v`.

Run the builds separately and set `tb_Pipeline_top` as the simulation top. Make `memfile.hex` available in the simulator’s working directory (in Vivado, add it as a simulation source and check that it is copied to the simulation run directory). The screenshots above document the original Vivado runs; the adapted baseline testbench has not been rerun here.

## Results

| Metric | Baseline | LW-mitigated | Change |
| --- | ---: | ---: | ---: |
| Simulated cycles for this test | 12 | 11 | −8.33% |
| Genus estimated total area (µm²) | 43,074.16 | 47,769.35 | +10.90% |
| Genus estimated total power at 100 MHz (mW) | 3.009 | 3.157 | +4.91% |

The ASIC figures are 45 nm synthesis estimates, not silicon measurements. The Vivado simulation and the Genus synthesis are separate evaluations.

## Reference and release checks

- Kumar and Ray, [Micro-Architecture of LW Driven Bubble-Free Five-Stage Pipelined RISC-V Processor Core](https://doi.org/10.1109/TCSI.2025.3629838). See also the [author-uploaded full text](https://www.researchgate.net/publication/397519164_Micro-Architecture_of_LW_Driven_Bubble-Free_Five-Stage_Pipelined_RISC-V_Processor_Core_for_Energy_Constraint_Low-End_Application).
- Upstream RTL: [Navnofficial/rv32i-5stage-core](https://github.com/Navnofficial/rv32i-5stage-core). The upstream [Apache 2.0 license](LICENSE) is retained; modified source files carry provenance notices.
- The baseline RTL takes instructions on an external `InstrF` port; the archived LW-mitigated RTL reads a ROM initialization file. The archived optimized source is not independently matched to the Genus synthesis run. In particular, the examples as shown use address 2 for `LW` and `SW`; the demo alone does not establish architectural misalignment behavior.
