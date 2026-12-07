
## Table of Contents

1. Project Overview
   - Objectives and Specifications
   - Tools and Technology

2. SRAM Design and Implementation
   - 6T Bitcell Architecture and Operation
   - Initial Transistor Sizing
   - Peripheral Circuit Design
   - Integrated SRAM Schematic

3. Baseline Characterisation
   - Hold and Read Static Noise Margins
   - Write Trip Point
   - Dynamic Read and Write Performance
   - Minimum Write Pulse Width
   - Integrated Functional Verification
   - Baseline Performance and Power Metrics

4. Control Timing Optimisation
   - Sense Amplifier Enable Timing
   - Read Wordline Pulse Width
   - Write Enable Setup Time
   - Write Wordline and Enable Pulse Widths
   - Timing Optimisation Results

5. Transistor Sizing Optimisation
   - Design Space and Sweep Methodology
   - Static Stability Analysis and Shmoo Plots
   - Design Filtering and Shortlisting
   - Dynamic Performance and Power Analysis
   - Design Trade-offs and Final Selection

6. Sense Amplifier Optimisation
   - Transistor Sizing Sweep
   - Performance and Energy Trade-offs
   - Final Configuration

7. Final Design and Results
   - Final Transistor Dimensions and Control Timings
   - Bidirectional Functional Verification
   - Final Performance and Stability Metrics
   - Baseline vs Optimised Design
   - Comparison with Reference Designs

8. Reproducibility and Future Improvements
   - Repository Organisation
   - Simulation Instructions
   - Limitations and Future Work

9. References



## 1. Project Overview

This project presents the schematic-level design and optimisation of a single 6T SRAM bitcell with the peripheral circuitry required for read and write operations.

The design is implemented using the SKY130 process technology and characterised through SPICE simulations. Starting from an analytically sized baseline design, a systematic optimisation methodology is adopted to improve performance and stability while evaluating the associated energy and transistor sizing trade-offs.

The project involves three major optimisation stages:

- Control timing optimisation through four timing experiments.
- Joint bitcell transistor sizing optimisation across 27 design configurations.
- Sense amplifier optimisation across five transistor sizing configurations.

The final design is validated through bidirectional read and write operations and compared against the baseline design.

### 1.1 Objectives and Specifications

The primary objective is to improve read and write performance while maintaining sufficient stability and evaluating the associated energy and sizing trade-offs.

| Parameter | Specification |
|---|---|
| Process Technology | SKY130 – 130 nm CMOS |
| SRAM Architecture | 6T |
| Storage Capacity | 1 bit |
| Nominal Supply Voltage | 1.8 V |
| Process Corner | TT |
| Temperature | 27 °C |
| Channel Length | 0.15 µm |
| Sense Amplifier | StrongARM Latch |
| Design Level | Transistor-level Schematic |

Performance, stability and energy consumption are evaluated under nominal operating conditions. Total transistor width is used as a relative sizing metric rather than a physical layout area measurement.

### 1.2 Tools and Technology

| Tool | Purpose |
|---|---|
| SKY130A PDK | Technology-specific transistor models |
| Xschem | Transistor-level schematic design and netlist generation |
| Ngspice | DC and transient simulations |

Bash (Bourne Again Shell) and AWK (Aho, Weinberger and Kernighan) are used for automating parameter sweeps, extracting simulation metrics and processing results.

```mermaid
flowchart LR
    A["Xschem<br/>Schematic Design"] --> B["Bash<br/>Sweep Automation"]
    B --> C["Ngspice<br/>Simulation"]
    C --> D["AWK<br/>Metric Extraction"]
    D --> E["Design<br/>Optimisation"]
```




