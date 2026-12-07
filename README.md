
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

This project presents the schematic-level design and optimisation of a single 6T SRAM bitcell with the associated peripheral circuitry required for read and write operations.

The design is implemented using the SKY130 process technology and characterised through SPICE simulations. Starting from a baseline design, a systematic optimisation workflow is adopted to improve performance and stability while evaluating the associated energy and transistor sizing trade-offs.

The project involves three major optimisations:

- Control timing optimisation through timing experiments.
- Joint bitcell transistor sizing via **Shmoo Plots**.
- Sense amplifier optimisation.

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


### 1.2 Tools and Technology

| Tool | Purpose |
|---|---|
| SKY130A PDK | Technology-specific transistor models |
| Xschem | Transistor-level schematic design and netlist generation |
| Ngspice | DC and transient simulations |

Bash and AWK are used for automating parameter sweeps, extracting simulation metrics and processing results.

```mermaid
flowchart LR
    A["Xschem<br/>Schematic Design"] --> B["Bash<br/>Sweep Automation"]
    B --> C["Ngspice<br/>Simulation"]
    C --> D["AWK<br/>Metric Extraction"]
    D --> E["Design<br/>Optimisation"]
```


## 2. SRAM Design and Implementation

### 2.1 6T Bitcell Architecture and Operation

The 6T SRAM bitcell consists of two cross-coupled CMOS inverters and two NMOS access transistors. The cross-coupled inverters retain the stored data, while the access transistors provide controlled access to the storage nodes through the complementary bitlines.

<p align="center">
  <img src="figures/6t_sram_reference.png" width="450">
</p>

| Operation | Wordline | Bitline Condition |
|---|---|---|
| Hold | LOW | Storage nodes isolated from bitlines |
| Read | HIGH | Initially precharged to VDD |
| Write | HIGH | Driven to complementary logic levels |

The fundamental sizing trade-off arises from two conflicting requirements:

- **Read stability:** The pull-down transistor must be sufficiently strong relative to the access transistor to minimise read disturb.
- **Write ability:** The access transistor must be sufficiently strong relative to the pull-up transistor to overwrite the stored data.

### 2.2 Initial Transistor Sizing

The SKY130 NMOS and PMOS devices were characterised using DC simulations at a small drain-to-source voltage magnitude of 50 mV, with a transistor width of 1 µm and channel length of 0.15 µm.

The effective parameters extracted using the linear-region MOSFET current approximation are:

| Parameter | NMOS | PMOS |
|---|---:|---:|
| Effective Threshold Voltage Magnitude (V) | 0.7534 | 0.7548 |
| Effective Process Transconductance Parameter (µA/V²) | 244.04 | 49.61 |

The initial sizing is guided by the cell ratio (CR) and pull-up ratio (PR):

$$
CR=\frac{\beta_{PD}}{\beta_{AX}}
$$

$$
PR=\frac{\beta_{PU}}{\beta_{AX}}
$$

where the transistor strength parameter is:

$$
\beta=k'\frac{W}{L}
$$

A higher cell ratio improves read stability, whereas a lower pull-up ratio improves write ability.

Using the extracted device parameters and the approximate inverter switching threshold of 0.87 V, the square-law current analysis yields the following initial sizing guidelines:

- Target cell ratio of approximately 1.5.
- Access-to-pull-up width ratio greater than approximately 0.206.

Based on these considerations, the following baseline transistor dimensions are selected:

| Transistor | Width (µm) | Length (µm) |
|---|---:|---:|
| Pull-up (PU) | 2.000 | 0.15 |
| Pull-down (PD) | 1.000 | 0.15 |
| Access (AX) | 0.667 | 0.15 |

The resulting cell ratio is approximately 1.5, while the access-to-pull-up width ratio is 0.334.

These dimensions serve as the starting point for baseline characterisation and subsequent systematic transistor sizing optimisation.

The analytical calculations are based on simplified long-channel MOSFET equations and are used as sizing guidelines rather than guaranteed stability constraints.



