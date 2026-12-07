
## Table of Contents


## Table of Contents

1. [Project Overview](#1-project-overview)
   - [Objectives and Specifications](#11-objectives-and-specifications)
   - [Tools and Technology](#12-tools-and-technology)
2. [SRAM Design and Implementation](#2-sram-design-and-implementation)
   - [Initial Transistor Sizing](#21-initial-transistor-sizing)
   - [Integrated SRAM Schematic](#22-integrated-sram-schematic)
3. [Baseline Characterisation](#3-baseline-characterisation)
   - [Hold and Read Static Noise Margins](#31-hold-and-read-static-noise-margins)
   - [Write Trip Point](#32-write-trip-point)
   - [Dynamic Read and Write Performance](#33-dynamic-read-and-write-performance)
   - [Minimum Write Pulse Width](#34-minimum-write-pulse-width)
   - [Integrated Functional Verification](#35-integrated-functional-verification)
   - [Baseline Performance and Power Metrics](#36-baseline-performance-and-power-metrics)
4. [Control Timing Optimisation](#4-control-timing-optimisation)
   - [Sense Amplifier Enable Timing](#41-sense-amplifier-enable-timing)
   - [Read Wordline Pulse Width](#42-read-wordline-pulse-width)
   - [Write Enable Setup Time](#43-write-enable-setup-time)
   - [Timing Optimisation Results](#44-timing-optimisation-results)
5. [Transistor Sizing Optimisation](#5-transistor-sizing-optimisation)
   - [Design Space and Sweep Methodology](#51-design-space-and-sweep-methodology)
   - [Static Stability Analysis and Shmoo Plots](#52-static-stability-analysis-and-shmoo-plots)
   - [Design Filtering and Shortlisting](#53-design-filtering-and-shortlisting)
   - [Dynamic Performance and Power Analysis](#54-dynamic-performance-and-power-analysis)
   - [Design Trade-offs and Final Selection](#55-design-trade-offs-and-final-selection)
6. [Sense Amplifier Optimisation](#6-sense-amplifier-optimisation)
7. [Final Design and Results](#7-final-design-and-results)
   - [Final Transistor Dimensions and Control Timings](#71-final-transistor-dimensions-and-control-timings)
   - [Final Performance and Stability Metrics](#72-final-performance-and-stability-metrics)
   - [Baseline vs Optimised Design](#73-baseline-vs-optimised-design)
8. [Reproducibility and Future Improvements](#8-reproducibility-and-future-improvements)
9. [References](#9-references)


## 1. Project Overview

This project presents the schematic-level design and optimisation of a single 6T SRAM bitcell with the associated peripheral circuitry required for read and write operations.

<img width="862" height="650" alt="image" src="https://github.com/user-attachments/assets/9ace561e-1cc6-4fb4-825f-955e8526801c" />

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

## SRAM Design and Implementation

### 2.1 Initial Transistor Sizing

#### MOSFET Characterisation

The SKY130 NMOS and PMOS devices were characterised through DC simulations with W = 1 µm, L = 0.15 µm and a drain-to-source voltage magnitude of 50 mV.

Using the linear-region MOSFET current equation, the following effective device parameters were extracted:

| Parameter | NMOS | PMOS |
|---|---:|---:|
| Threshold Voltage Magnitude (V) | 0.7534 | 0.7548 |
| Process Transconductance Parameter (µA/V²) | 244.04 | 49.61 |

#### CMOS Inverter Characterisation

A CMOS inverter with a PMOS width of 2 µm and NMOS width of 1 µm was characterised to establish the switching threshold of the inverters forming the SRAM storage latch.

<img width="881" height="917" alt="image" src="https://github.com/user-attachments/assets/46fbfd72-8d88-4065-bc57-f2520a2c2f4f" />

<p align="center">
  <i>Voltage transfer characteristic of the CMOS inverter.</i>
</p>

The inverter switching threshold, defined by the condition where the input and output voltages are equal, was approximately 0.87 V.

This value serves as a reference for the analytical read stability and write ability calculations.

#### Bitcell Sizing

The initial transistor dimensions are governed by two strength ratios:

| Ratio | Expression | Design Requirement |
|---|---|---|
| Cell Ratio (CR) | $\beta_{PD}/\beta_{AX}$ | Higher for better read stability |
| Pull-up Ratio (PR) | $\beta_{PU}/\beta_{AX}$ | Lower for better write ability |

The transistor strength parameter is defined as:

$$
\beta=k'\frac{W}{L}
$$

Using the extracted device parameters and inverter switching threshold, the analytical sizing approach provides the following guidelines:

- Target cell ratio of approximately 1.5 to limit read disturb.
- Access-to-pull-up width ratio greater than approximately 0.206 to facilitate writing.

Based on these considerations, the baseline bitcell dimensions are selected as follows:

| Transistor | Width (µm) | Length (µm) |
|---|---:|---:|
| Pull-up (PU) | 2.000 | 0.15 |
| Pull-down (PD) | 1.000 | 0.15 |
| Access (AX) | 0.667 | 0.15 |

These dimensions provide a starting point for simulation-based characterisation and optimisation, rather than an analytically guaranteed optimum.


### 2.2 Integrated SRAM Schematic

The 6T bitcell and its peripheral circuits are integrated into a complete 36-transistor SRAM implementation in Xschem.

| Circuit | Transistor Count |
|---|---:|
| 6T Bitcell | 6 |
| Precharge and Equalisation | 3 |
| Wordline Driver | 4 |
| Write Driver | 12 |
| StrongARM Sense Amplifier | 11 |
| **Total** | **36** |

Each bitline is loaded with a 20 fF capacitor to model an assumed capacitive load.

<img width="907" height="808" alt="image" src="https://github.com/user-attachments/assets/49b375ee-2ead-4294-97f6-e920824b09c8" />

<p align="center">
  <i>Complete transistor-level SRAM implementation in Xschem.</i>
</p>


## 3. Baseline Characterisation

The initial SRAM design is characterised under nominal operating conditions (TT, 1.8 V, 27 °C) to establish a reference for subsequent optimisation.

Both static stability and dynamic performance are evaluated.

### 3.1 Hold and Read Static Noise Margins

Static Noise Margin (SNM) quantifies the maximum DC noise voltage that the SRAM cell can tolerate without losing its stored state.

The SNM is extracted from the butterfly characteristic formed by the voltage transfer characteristics of the two cross-coupled inverters. It corresponds to the side length of the largest square that fits within the smaller lobe of the butterfly curve.

#### Hold Static Noise Margin (HSNM)

The wordline is deasserted, isolating the storage nodes from the bitlines.

<img width="610" height="511" alt="image" src="https://github.com/user-attachments/assets/fb0aa3d4-4f8e-451e-bd28-f38237977e49" />


  <i>Butterfly characteristic under hold conditions.</i>
</p>

#### Read Static Noise Margin (RSNM)

Both bitlines are maintained at VDD and the wordline is asserted. The access transistors introduce a voltage disturbance at the storage node holding logic 0.

<img width="596" height="500" alt="image" src="https://github.com/user-attachments/assets/6d9c825a-a63d-4b6d-8314-3009f119c1c9" />


  <i>Butterfly characteristic under read conditions.</i>
</p>

#### SNM Extraction

The butterfly curves are rotated by 45 degrees using the coordinate transformation:

$$
u=\frac{V_{QB}-V_Q}{\sqrt{2}}
$$

$$
v=\frac{V_{QB}+V_Q}{\sqrt{2}}
$$

The maximum separation between the rotated curves is determined for each lobe. The smaller of these two maximum separations is divided by √2 to obtain the SNM.

#### Results

| Metric | Baseline Result |
|---|---:|
| HSNM | 717.25 mV |
| RSNM | 394.49 mV |
| Reduction in SNM during read | 45.0% |

The reduction in noise margin during reading results from contention between the access and pull-down transistors.


### 3.2 Write Trip Point

The Write Trip Point (WTP) is the bitline voltage at which the SRAM cell changes its stored state during a DC write operation.

To extract the WTP:

- The cell is initialised to a known logic state.
- The wordline is held at VDD.
- One bitline is maintained at VDD while the other is swept from VDD towards ground.
- The bitline voltage corresponding to the crossover of Q and QB is extracted.

<img width="948" height="395" alt="image" src="https://github.com/user-attachments/assets/39d7736a-81d8-48cf-9de6-b9a9884f755e" />

<i>DC write characteristics for complementary bitline sweeps.</i>
</p>

| Metric | Baseline Result |
|---|---:|
| Write Trip Point | 441.62 mV |

A higher WTP indicates better write ability, since a smaller reduction in bitline voltage is sufficient to flip the stored state.


### 3.3 Dynamic Read and Write Performance

Transient simulations are performed to evaluate the read and write behaviour of the baseline bitcell under nominal operating conditions.

#### Dynamic Read

Both bitlines are initially precharged to VDD. After disabling precharge, the wordline is asserted, causing one of the bitlines to discharge according to the stored data.

<img width="972" height="457" alt="image" src="https://github.com/user-attachments/assets/65a0cb52-414c-4519-a1ae-4d78490ea549" />

<i>Bitline discharge and storage node disturbance during a read operation.</i>
</p>

The intrinsic read delay is measured from the 50% rising transition of WL to the development of a 100 mV bitline voltage differential.

| Parameter | Result |
|---|---:|
| Bitline Capacitance | 20 fF per bitline |
| Intrinsic Read Delay | 24.86 ps |
| Maximum Read Disturb | 192.07 mV |
| Read Cycle Energy | 73.54 fJ |

The stored data remains unchanged despite the temporary voltage disturbance at the storage node holding logic 0.

#### Dynamic Write

Complementary voltages are applied to the bitlines, and the wordline is asserted to overwrite the stored data.

<img width="927" height="435" alt="image" src="https://github.com/user-attachments/assets/84c05799-d511-4477-8b65-3f2806da6cd5" />

<i>Successful write-1 and write-0 operations.</i>
</p>

The intrinsic write delay is measured from the 50% rising transition of WL to the 50% transition of the storage nodes.

| Parameter | Result |
|---|---:|
| Storage Node Rising Delay | 85.95 ps |
| Storage Node Falling Delay | 66.08 ps |

Both read and write operations are verified for complementary logic states.

These measurements establish the intrinsic bitcell performance. The complete read and write latencies, including peripheral circuitry, are evaluated separately.


### 3.4 Minimum Write Pulse Width

The minimum wordline pulse width required for a successful write operation is investigated by progressively reducing the duration of the wordline pulse while maintaining complementary bitline voltages.

The wordline rise and fall times are each set to 10 ps for this experiment.

An initial coarse sweep is followed by a finer sweep near the transition between successful and unsuccessful write operations.

| WL High-Level Duration | Write Result |
|---:|---|
| 100 ps | PASS |
| 40 ps | PASS |
| 39 ps | FAIL |
| 30 ps | FAIL |

The minimum successful high-level duration observed in the sweep is 40 ps.

Accounting for the rising and falling edges, the corresponding pulse width measured between the 50% voltage crossings is:

$$
t_{\mathrm{WL,50\%}} = 40 + 5 + 5 = 50~\text{ps}
$$

Thus, the minimum successful wordline pulse width observed under these simulation conditions is approximately 50 ps.


### 3.5 Integrated Functional Verification

The complete SRAM system is verified through sequential write and read operations under nominal operating conditions.

The simulation sequence consists of five stages:

| Time Interval | Operation |
|---|---|
| 0–5 ns | Initial bitline precharge |
| 5–25 ns | Write operation and data retention |
| 25–30 ns | Bitline precharge |
| 30–50 ns | Read operation and sense amplification |
| After read | Data retention and sense amplifier reset |

During writing, the write driver establishes complementary bitline voltages before wordline assertion.

During reading, the stored data produces a bitline voltage differential, which is converted into full-swing complementary outputs by the StrongARM sense amplifier.

#### Write-1 and Read-1 Verification
<img width="978" height="536" alt="image" src="https://github.com/user-attachments/assets/e642f174-3f47-4128-bb28-3a524bb23a7f" />

#### Write-0 and Read-0 Verification
<img width="935" height="525" alt="image" src="https://github.com/user-attachments/assets/775250d3-c0bd-4fae-a6cc-8dbde0ab0937" />

The waveforms demonstrate:

- Correct sequencing of precharge, write enable, wordline and sense amplifier enable signals.
- Successful write operations for both logic states.
- Correct bitline discharge during reading.
- Full-swing complementary sense amplifier outputs during evaluation.
- Preservation of the stored data following the read operation.


### 3.6 Baseline Performance and Power Metrics

The integrated SRAM is characterised to evaluate the delays introduced by the peripheral circuits, overall access latency, energy consumption and standby power.

#### Performance

| Metric | Baseline Result |
|---|---:|
| Wordline Driver Rising Propagation Delay | 51.30 ps |
| Wordline Driver Falling Propagation Delay | 58.96 ps |
| Wordline Rise Time (10–90%) | 22.36 ps |
| Wordline Fall Time (90–10%) | 15.83 ps |
| Bitline Differential Development Time (100 mV) | 18.59 ps |
| Sense Amplifier Delay | 44.53 ps |
| Total Read Delay | 544.53 ps |
| Write Delay (WL_IN to Rising Storage Node) | 133.67 ps |
| Maximum Read Disturb | 194.15 mV |

The total read delay includes the time between wordline input assertion and sense amplifier activation, followed by the sense amplifier evaluation delay.

#### Energy Consumption and Standby Power

| Metric | Baseline Result |
|---|---:|
| Write Cycle Energy | 221.99 fJ |
| Bitcell Standby Power | 0.588 nW |
| Peripheral Standby Power | 0.644 nW |
| Total Standby Power | 1.232 nW |

Energy consumption is calculated by integrating the power drawn from the bitcell and peripheral supply sources.

$$
E=\int_{t_1}^{t_2}\left[P_{cell}(t)+P_{peri}(t)\right]dt
$$

#### Optimisation Opportunities

The baseline characterisation identifies the following opportunities for improvement:

- Excessive waiting time before sense amplifier activation.
- Unnecessarily long read wordline pulses, resulting in excessive bitline discharge.
- Excessive write enable setup time.
- Longer write wordline and write enable pulses than required.
- Conflicting read stability and write ability requirements arising from transistor sizing.


## 4. Control Timing Optimisation

Before modifying the transistor dimensions, the control timings of the integrated SRAM are optimised to eliminate unnecessary delays and reduce energy consumption.

The original bitcell and peripheral transistor dimensions are retained throughout this stage, allowing the effects of timing optimisation to be evaluated independently.

### 4.1 Sense Amplifier Enable Timing

In the baseline design, the sense amplifier is enabled 500 ps after the assertion of the wordline input. This introduces a significant waiting time into the overall read latency.

Reducing this waiting time allows earlier sensing, but also reduces the bitline voltage differential available to the sense amplifier.

The total read delay is defined as:

$$
t_{\mathrm{read}}=t_{\mathrm{wait}}+t_{\mathrm{SA}}
$$

where:

- Waiting time: WL_IN rising to SAE rising.
- Sense amplifier delay: SAE rising to the falling sense amplifier output.
- Total read delay: WL_IN rising to the falling sense amplifier output.

All timing measurements use the corresponding 50% voltage crossings.

#### Sweep Results

The SAE waiting time is progressively reduced while retaining the original transistor dimensions and remaining control timings.

| SAE Waiting Time (ps) | Bitline Differential at SAE (mV) | SA Delay (ps) | Total Read Delay (ps) | Result |
|---:|---:|---:|---:|---|
| 500 | 1839.67 | 44.53 | 544.53 | PASS |
| 200 | 1166.09 | 44.70 | 244.70 | PASS |
| 150 | 816.74 | 44.86 | 194.86 | PASS |
| 100 | 375.59 | 45.41 | 145.41 | PASS |
| 80 | 193.25 | 46.14 | 126.14 | PASS |
| 60 | 23.22 | 47.53 | 107.53 | PASS |

<img width="1781" height="1017" alt="image" src="https://github.com/user-attachments/assets/29e5e72f-1736-48ce-b079-6d76421e809a" />

<i>Effect of sense amplifier activation timing on read latency and available bitline voltage differential.</i>
</p>

#### Design Selection

Although the 60 ps waiting time achieves the lowest read latency, the available bitline differential is only 23.22 mV.

Increasing the waiting time to 80 ps provides a substantially larger differential of 193.25 mV at the expense of approximately 18.62 ps in additional read latency.

Therefore, an SAE waiting time of 80 ps is selected as a nominal design compromise.

| Metric | Baseline | Optimised |
|---|---:|---:|
| SAE Waiting Time | 500 ps | 80 ps |
| Total Read Delay | 544.53 ps | 126.14 ps |

The resulting reduction in total read delay is approximately 76.84%.


### 4.2 Read Wordline Pulse Width Optimisation

Once the sense amplifier has resolved the stored data, further bitline discharge is unnecessary and increases the energy required for subsequent precharging.

The read wordline pulse duration is progressively reduced while maintaining the previously selected SAE waiting time of 80 ps.

The WL_IN rise and fall times are retained at 100 ps each.

#### Sweep Results

| WL_IN High-Level Duration (ps) | Minimum Discharging Bitline Voltage (V) | Read Energy (fJ) | Read Delay (ps) |
|---:|---:|---:|---:|
| 10000 | -0.0275 | 206.34 | 126.14 |
| 500 | -0.0232 | 202.93 | 126.14 |
| 200 | 0.0470 | 198.66 | 126.14 |
| 100 | 0.3079 | 183.19 | 126.14 |
| 50 | 0.5896 | 166.69 | 126.14 |

All configurations successfully complete the read operation.

<img width="1780" height="998" alt="image" src="https://github.com/user-attachments/assets/65e854c9-0909-44f0-95e3-0a27084aed59" />

<i>Effect of read wordline pulse duration on read energy and bitline discharge.</i>
</p>

#### Design Selection

A WL_IN high-level duration of 50 ps is selected, as it achieves the lowest read energy among the evaluated configurations without increasing read latency.

The corresponding wordline timing characteristics are:

| Parameter | Selected Value |
|---|---:|
| WL_IN High-Level Duration | 50 ps |
| WL_IN Pulse Width (50% to 50%) | 150 ps |
| Actual WL Pulse Width (50% to 50%) | 157.41 ps |
| Actual WL Rise Time (10–90%) | 20.76 ps |
| Actual WL Fall Time (90–10%) | 15.47 ps |

#### Improvement

| Metric | Before Optimisation | After Optimisation |
|---|---:|---:|
| WL_IN High-Level Duration | 10000 ps | 50 ps |
| Read Energy | 206.34 fJ | 166.69 fJ |
| Read Delay | 126.14 ps | 126.14 ps |

The selected configuration achieves a 19.22% reduction in read energy without any read latency penalty.


### 4.3 Write Enable Setup Time Optimisation

Before asserting the wordline during a write operation, the write driver must establish the required complementary bitline voltages.

In the baseline design, WE is asserted 3 ns before WL_IN. This introduces unnecessary latency if the bitlines settle much earlier.

#### Bitline Setup Time Measurement

The bitline setup time is measured from the 50% rising transition of WE to the point at which the discharging bitline reaches 10% of VDD.

At the nominal supply voltage:

$$
V_{\mathrm{BL,target}}=0.1V_{DD}=0.18~\text{V}
$$

The measured bitline setup time is approximately 111.45 ps.

Based on this measurement, the WE lead time is reduced from 3 ns to 200 ps, providing additional settling time before wordline input assertion.

#### Optimised Control Timing

| Parameter | Baseline | Optimised |
|---|---:|---:|
| WE Assertion Start | 7 ns | 9.8 ns |
| WL_IN Assertion Start | 10 ns | 10 ns |
| WE Lead Time | 3000 ps | 200 ps |

<img width="525" height="617" alt="image" src="https://github.com/user-attachments/assets/fd9a4476-338e-4c45-ae5f-e9e7d795d21d" />

<i>Measurement of bitline setup time following write enable assertion.</i>
</p>

<img width="942" height="503" alt="image" src="https://github.com/user-attachments/assets/1aedb7de-7fe8-4eb9-a91e-6dd9bde9e84e" />

<i>Successful write operation with reduced write enable lead time.</i>
</p>

#### Improvement

The overall write latency is measured from the 50% rising transition of WE to the 50% rising transition of the storage node.

| Metric | Baseline | Optimised |
|---|---:|---:|
| WE Lead Time | 3000 ps | 200 ps |
| Overall Write Latency | 3133.67 ps | 333.68 ps |

The optimisation achieves an approximately 89.35% reduction in overall write latency by eliminating unnecessary bitline preparation time.


### 4.4 Timing Optimisation Summary

Control timing optimisation significantly improves SRAM performance and read energy consumption without modifying any transistor dimensions.

| Metric | Original Baseline | Timing-Optimised | Improvement |
|---|---:|---:|---:|
| SAE Waiting Time | 500 ps | 80 ps | 84.00% |
| Total Read Latency | 544.53 ps | 126.14 ps | 76.84% |
| Read Cycle Energy | 206.34 fJ | 166.69 fJ | 19.22% |
| WE Lead Time | 3000 ps | 200 ps | 93.33% |
| Overall Write Latency | 3133.67 ps | 333.68 ps | 89.35% |

<img width="933" height="442" alt="image" src="https://github.com/user-attachments/assets/d9e94d17-26ca-42f5-9e54-12bf40060fd3" />


## 5. Transistor Sizing Optimisation

Following control timing optimisation, the bitcell transistor dimensions are optimised to improve stability and performance while evaluating the associated energy and sizing trade-offs.

The optimised control timings and peripheral transistor dimensions are held constant throughout this stage.

### 5.1 Design Space and Sweep Methodology

A joint parameter sweep is performed across the pull-up (PU), pull-down (PD) and access (AX) transistor widths.

| Transistor Group | Width Values (µm) | Baseline Width (µm) |
|---|---|---:|
| Pull-up (PU) | 1, 2, 2.5 | 2 |
| Pull-down (PD) | 0.5, 1, 1.5 | 1 |
| Access (AX) | 0.42, 0.667, 1 | 0.667 |

The channel length is maintained at 0.15 µm for all transistors.

The total number of configurations evaluated is:

$$
N = 3 \times 3 \times 3 = 27
$$

Joint sizing allows the combined effects of transistor strengths on SRAM stability and performance to be investigated.

#### Automated Simulation Methodology

Bash scripts automate parameterised netlist generation and Ngspice simulations, while AWK routines extract the following static stability metrics:

- Hold Static Noise Margin (HSNM)
- Read Static Noise Margin (RSNM)
- Write Trip Point (WTP)

The extracted metrics are consolidated into CSV files and visualised using Shmoo plots to shortlist stable configurations for further dynamic performance and energy analysis.


### 5.2 Static Stability Analysis and Shmoo Plots

The 27 transistor sizing configurations are evaluated using HSNM, RSNM and WTP as the static stability metrics.

The results are visualised using Shmoo plots.

#### Hold Static Noise Margin (HSNM)

<img width="962" height="338" alt="image" src="https://github.com/user-attachments/assets/5cf48da2-8758-49dc-9b45-7eb484a83f63" />

<img src="figures/hsnm_shmoo.png" width="950">
</p>

HSNM varies between 695.10 mV and 717.25 mV across the design space.

The access transistor width has negligible influence on HSNM because the access transistors are disabled during hold. The noise margin is primarily determined by the strength balance between the pull-up and pull-down transistors.

#### Read Static Noise Margin (RSNM)

<img width="965" height="328" alt="image" src="https://github.com/user-attachments/assets/78bfcc8b-00d4-40c9-97f1-890a35ad5aa0" />

<img src="figures/rsnm_shmoo.png" width="950">
</p>

RSNM varies between 191.89 mV and 545.71 mV.

Increasing the pull-down transistor width or reducing the access transistor width improves read stability by limiting the voltage disturbance at the storage node holding logic 0.

#### Write Trip Point (WTP)

<img width="962" height="332" alt="image" src="https://github.com/user-attachments/assets/26a37a7c-91e1-4a73-ad53-755fb56992dc" />

<img src="figures/wtp_shmoo.png" width="950">
</p>

The extracted WTP values range from 14.63 mV to 786.63 mV.

Increasing the access transistor width or reducing the pull-up transistor width improves write ability.

Three configurations with weak access transistors and relatively strong pull-up and pull-down transistors return NA, indicating that a valid write crossover could not be extracted during the DC sweep.

#### Key Observations

- HSNM is comparatively insensitive to the evaluated transistor sizing variations.
- Stronger pull-down and weaker access transistors favour read stability.
- Stronger access and weaker pull-up transistors favour write ability.
- Maximising RSNM alone can severely compromise write ability.


### 5.3 Design Filtering and Shortlisting

The static sweep results are filtered using the following minimum stability requirements:

| Metric | Minimum Requirement |
|---|---:|
| HSNM | 650 mV |
| RSNM | 350 mV |
| WTP | 350 mV |

These thresholds are project-specific design constraints chosen to maintain a reasonable balance between hold stability, read stability and write ability.

#### Shortlisted Designs

| Design | PU (µm) | PD (µm) | AX (µm) | HSNM (mV) | RSNM (mV) | WTP (mV) |
|---|---:|---:|---:|---:|---:|---:|
| Baseline | 2 | 1 | 0.667 | 717.25 | 394.49 | 441.62 |
| A | 1 | 0.5 | 0.42 | 702.51 | 365.69 | 499.63 |
| B | 1 | 1 | 0.42 | 706.49 | 473.22 | 376.63 |
| C | 1 | 1 | 0.667 | 706.49 | 373.54 | 627.62 |
| D | 1 | 1.5 | 0.667 | 695.10 | 434.80 | 571.62 |

<img width="878" height="612" alt="image" src="https://github.com/user-attachments/assets/e2ccec58-29a3-4351-a30f-1714495a48e2" />

| Design | Primary Advantage |
|---|---|
| Baseline | Reference configuration |
| A | Minimum total transistor width among the shortlisted designs |
| B | Higher read stability |
| C | Higher write ability |
| D | Balance between read stability and write ability |

The Chosen designs are further analysed based on their dynamic performance metrics...


### 5.4 Dynamic Performance and Power Analysis

The shortlisted configurations are evaluated through transient simulations using identical peripheral circuitry, bitline capacitances and optimised control timings.

Bash automates the generation of individual SPICE netlists and execution of simulations, while Ngspice measurement routines extract the performance and energy metrics.

#### Static Stability Comparison

| Metric (mV) | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| HSNM | 717.25 | 702.51 | 706.49 | 706.49 | 695.10 |
| RSNM | 394.49 | 365.69 | 473.22 | 373.54 | 434.80 |
| WTP | 441.62 | 499.63 | 376.63 | 627.62 | 571.62 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/8a515f22-882d-4af7-bb63-ed90624cc84f" />

<img src="figures/shortlisted_static_metrics.png" width="800">
</p>

#### Read and Write Performance

| Metric (ps) | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| Read Delay | 126.17 | 127.68 | 126.98 | 126.18 | 125.99 |
| Write Delay | 333.68 | 312.13 | 340.54 | 304.07 | 317.26 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/6f5fa11d-5306-4cb8-82cd-aeaec70a1c09" />

<img src="figures/shortlisted_latency.png" width="800">
</p>

#### Energy Consumption

| Metric (fJ) | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| Read Energy | 166.70 | 140.16 | 146.43 | 166.69 | 172.34 |
| Write Energy | 222.02 | 189.39 | 203.73 | 197.63 | 207.40 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/6bb40151-5089-4d2d-b463-67c0209031e5" />

<img src="figures/shortlisted_energy.png" width="800">
</p>

#### Read Disturb

| Metric (mV) | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| Maximum Read Disturb | 195.12 | 258.47 | 128.15 | 195.74 | 131.79 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/b924e6a8-fbaa-4fd1-bdaf-213bdd3b26c5" />

<img src="figures/shortlisted_read_disturb.png" width="800">
</p>

#### Standby Power

| Metric (nW) | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| Standby Power | 1.2315 | 1.2260 | 1.2262 | 1.2263 | 1.2263 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/cd7840aa-d5ac-4895-9118-ca463e5e7f75" />

<img src="figures/shortlisted_standby.png" width="800">
</p>

#### Relative Bitcell Size

The total bitcell transistor width is used as a relative sizing metric because physical layout is outside the scope of this project.

$$
W_{\mathrm{total}}=2(W_{PU}+W_{PD}+W_{AX})
$$

| Metric | Baseline | A | B | C | D |
|---|---:|---:|---:|---:|---:|
| Total Width (µm) | 7.334 | 3.840 | 4.840 | 5.334 | 6.334 |
| Width Reduction (%) | — | 47.64 | 34.01 | 27.27 | 13.64 |

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/fdb9780f-4a49-4b35-b240-0cf7dbb491f5" />

<img src="figures/shortlisted_width.png" width="800">
</p>

All configurations successfully complete the nominal write-0 and read-0 verification sequence.


### 5.5 Design Trade-offs and Final Selection

The shortlisted configurations offer different advantages depending on the design priority.

| Design | Primary Advantage | Reason | Limitation | Reason |
|---|---|---|---|---|
| A | Lowest energy consumption and transistor width | Smaller transistors reduce parasitic capacitance and switching energy | Highest read disturb | Weak pull-down transistors are less effective at maintaining the logic-0 storage node |
| B | Highest read stability and lowest read disturb | Smaller access transistors increase the cell ratio | Lower write ability and highest write latency | Weak access transistors struggle to overcome the pull-up transistors during writing |
| C | Highest write ability and lowest write latency | Weaker pull-up transistors and wider access transistors facilitate storage node switching | Lower read stability than B and D | Lower cell ratio allows greater read disturb |
| D | Balanced read stability, write ability and performance | Stronger pull-down and weaker pull-up transistors improve both read stability and write ability | Lower HSNM and higher read energy than the baseline | Altered inverter strength balance reduces HSNM, while stronger pull-down transistors promote bitline discharge |

#### Final Design Selection

Design D is selected because it provides a favourable balance between read stability, write ability and dynamic performance.

Compared with the timing-optimised baseline, the pull-up width is reduced from 2 µm to 1 µm, while the pull-down width is increased from 1 µm to 1.5 µm. The access transistor width remains unchanged.

| Transistor | Baseline Width (µm) | Design D Width (µm) |
|---|---:|---:|
| Pull-up | 2 | 1 |
| Pull-down | 1 | 1.5 |
| Access | 0.667 | 0.667 |

The stronger pull-down transistors improve read stability and reduce read disturb, while the weaker pull-up transistors improve write ability by reducing contention during writing.

#### Improvement over Timing-Optimised Baseline

| Metric | Baseline | Design D | Change |
|---|---:|---:|---:|
| HSNM (mV) | 717.25 | 695.10 | −3.09% |
| RSNM (mV) | 394.49 | 434.80 | +10.22% |
| WTP (mV) | 441.62 | 571.62 | +29.44% |
| Read Delay (ps) | 126.17 | 125.99 | −0.14% |
| Write Delay (ps) | 333.68 | 317.26 | −4.92% |
| Read Energy (fJ) | 166.70 | 172.34 | +3.39% |
| Write Energy (fJ) | 222.02 | 207.40 | −6.58% |
| Read Disturb (mV) | 195.12 | 131.79 | −32.45% |
| Standby Power (nW) | 1.2315 | 1.2263 | −0.42% |
| Total Bitcell Width (µm) | 7.334 | 6.334 | −13.64% |

#### Associated Trade-offs

The stronger NMOS and weaker PMOS transistors are expected to shift the inverter switching threshold towards a lower voltage, resulting in less balanced inverter noise margins and explaining the observed reduction in HSNM.

The increase in read energy is consistent with stronger pull-down transistors promoting greater bitline discharge during the fixed read pulse, increasing the energy required for subsequent precharging.

Despite these modest trade-offs, Design D achieves substantial improvements in read stability, write ability and read disturb while reducing write latency, write energy and total transistor width.

Design D is therefore selected for subsequent optimisation.


## 6. Sense Amplifier Optimisation

Following bitcell optimisation, the StrongARM sense amplifier is further optimised to reduce read latency.

Five transistor sizing configurations are evaluated while retaining Design D and the optimised control timings.

| Configuration | Input NMOS (µm) | Tail NMOS (µm) | Regenerative NMOS (µm) | Regenerative PMOS (µm) | SA Delay (ps) | Read Delay (ps) | Read Energy (fJ) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Existing | 2 | 4 | 2 | 2 | 45.99 | 125.99 | 172.34 |
| A | 4 | 4 | 2 | 2 | 48.51 | 128.51 | 191.25 |
| **B** | **2** | **8** | **2** | **2** | **38.18** | **118.18** | **181.32** |
| C | 2 | 4 | 4 | 2 | 50.01 | 130.01 | 190.93 |
| D | 2 | 4 | 2 | 4 | 50.64 | 130.64 | 182.37 |

Configuration B is selected. Increasing the tail NMOS width from 4 µm to 8 µm strengthens the discharge path during evaluation, accelerating the sensing operation.

The selected configuration achieves:

- **16.98% reduction in sense amplifier delay.**
- **6.20% reduction in overall read latency.**
- 5.21% increase in read energy. (A reasonable tradeoff)

The selected sense amplifier configuration is integrated with the optimised bitcell to establish the final SRAM design.


## 7. Final Design and Results

The final SRAM design combines the optimised control timings, Design D bitcell dimensions and the optimised StrongARM sense amplifier.

### 7.1 Final Transistor Dimensions and Control Timings

| Transistor Group | Initial Width (µm) | Final Width (µm) |
|---|---:|---:|
| Bitcell Pull-up | 2 | 1 |
| Bitcell Pull-down | 1 | 1.5 |
| Bitcell Access | 0.667 | 0.667 |
| Sense Amplifier Tail NMOS | 4 | 8 |

All remaining transistor dimensions are unchanged, with a channel length of 0.15 µm throughout the design.

The final control timing configuration is:

| Timing Parameter | Final Value |
|---|---:|
| SAE Waiting Time | 80 ps |
| Read WL_IN High-Level Duration | 50 ps |
| Write WL_IN High-Level Duration | 100 ps |
| WE Lead Time | 200 ps |
| WE High-Level Duration | 500 ps |
| WL_IN Rise and Fall Durations | 100 ps |

The final optimised SRAM successfully passes both write-0/read-0 and write-1/read-1 functional verification sequences under nominal operating conditions (TT, 1.8 V, 27 °C).


### 7.2 Final Performance and Stability Metrics

The final optimised SRAM is characterised under nominal operating conditions (TT, 1.8 V, 27 °C).

#### Static Stability

| Metric | Final Value |
|---|---:|
| Hold Static Noise Margin (HSNM) | 695.100 mV |
| Read Static Noise Margin (RSNM) | 434.804 mV |
| Write Trip Point (WTP) | 571.624 mV |

#### Wordline Driver Performance

| Metric | Write-0 / Read-0 | Write-1 / Read-1 |
|---|---:|---:|
| WL Rising Propagation Delay (ps) | 51.301 | 51.301 |
| WL Falling Propagation Delay (ps) | 58.972 | 58.972 |
| WL Rise Time (ps) | 22.536 | 22.539 |
| WL Fall Time (ps) | 15.828 | 15.827 |
| Actual Write WL Pulse Width (ps) | 207.671 | 207.671 |
| Actual Read WL Pulse Width (ps) | 157.473 | 157.472 |

#### Dynamic Performance

| Metric | Write-0 / Read-0 | Write-1 / Read-1 |
|---|---:|---:|
| Bitline Write Setup Time (ps) | 111.494 | 109.111 |
| Cell Write Rising Transition Delay (ps) | 65.955 | 65.949 |
| Cell Write Falling Transition Delay (ps) | 39.242 | 39.229 |
| Overall Write Delay (ps) | 317.257 | 317.251 |
| Bitline Differential Development Time to 100 mV (ps) | 18.003 | 18.029 |
| Bitline Differential at SAE Assertion (mV) | 208.452 | 207.879 |
| Sense Amplifier Delay (ps) | 38.181 | 38.197 |
| Overall Read Delay (ps) | 118.181 | 118.197 |
| Maximum Read Disturb (mV) | 131.596 | 131.729 |

#### Energy Consumption

| Metric (fJ) | Write-0 / Read-0 | Write-1 / Read-1 |
|---|---:|---:|
| Bitcell Write Energy | 20.629 | 20.627 |
| Peripheral Write Energy | 186.735 | 186.578 |
| Total Write Energy | 207.363 | 207.205 |
| Bitcell Read Energy | 0.014 | 0.014 |
| Peripheral Read Energy | 181.306 | 181.349 |
| Total Read Energy | 181.320 | 181.363 |

#### Standby Power

| Metric (nW) | Write-0 / Read-0 | Write-1 / Read-1 |
|---|---:|---:|
| Bitcell Standby Power | 0.5827 | 0.5827 |
| Peripheral Standby Power | 0.6393 | 1.2167 |
| Total Standby Power | 1.2220 | 1.7994 |


### 7.3 Baseline vs Optimised Design

The final SRAM design incorporates control timing optimisation, bitcell transistor sizing and sense amplifier sizing. The cumulative improvements over the original baseline are summarised below.

| Metric | Original Baseline | Final Optimised Design | Change |
|---|---:|---:|---:|
| HSNM (mV) | 717.25 | 695.10 | −3.09% |
| RSNM (mV) | 394.49 | 434.80 | +10.22% |
| WTP (mV) | 441.62 | 571.62 | +29.44% |
| Read Delay (ps) | 544.53 | 118.18 | −78.30% |
| Write Delay (ps) | 3133.67 | 317.26 | −89.88% |
| Read Energy* (fJ) | 206.34 | 181.32 | −12.12% |
| Write Energy (fJ) | 221.99 | 207.36 | −6.59% |
| Read Disturb (mV) | 194.15 | 131.60 | −32.22% |
| Standby Power (nW) | 1.2315 | 1.2220 | −0.77% |
| Total Bitcell Width (µm) | 7.334 | 6.334 | −13.64% |

The comparison uses the nominal write-0/read-0 sequence for consistency. Read delay is measured from WL_IN assertion to sense amplifier output resolution, while write delay is measured from WE assertion to the rising storage node transition, using 50% voltage crossings.

<img width="1580" height="877" alt="image" src="https://github.com/user-attachments/assets/e3d773ea-5bfc-4e3c-8451-329bd396baac" />

<img src="figures/final_latency_comparison.png" width="800">
</p>

<img width="1580" height="894" alt="image" src="https://github.com/user-attachments/assets/050c4e1b-4652-41e0-a76c-43ba6122e954" />

<img src="figures/final_energy_comparison.png" width="800">
</p>

<img width="1580" height="877" alt="image" src="https://github.com/user-attachments/assets/7ce1361f-c8b9-48cd-9118-6d031a6e1207" />

<img src="figures/final_stability_comparison.png" width="800">
</p>

Control timing optimisation contributes the largest reduction in access latency by eliminating unnecessary waiting periods.

Bitcell sizing improves read stability and write ability while reducing read disturb and total transistor width. Sense amplifier sizing further reduces read latency at the expense of increased read energy relative to the timing-optimised baseline.


## 8. Reproducibility

The schematics, SPICE netlists, automation scripts, numerical results and characterisation figures are provided to support reproducibility of the design and optimisation methodology.

**Repository Organisation**

| Directory | Contents |
|---|---|
| `schematics/` | Xschem circuit schematics |
| `netlists/` | SPICE netlists and bitcell definitions |
| `scripts/` | Bash scripts for characterisation, parameter sweeps and functional verification |
| `results/` | Numerical simulation results in CSV format |
| `figures/` | Simulation waveforms, characterisation plots and comparison graphs |

**Required Tools**

- SKY130A Process Design Kit
- Xschem
- Ngspice
- Bash and AWK
- Linux or Windows Subsystem for Linux (WSL)

**Simulation Procedure**

1. Install the required tools and configure the SKY130A PDK.
2. Update the PDK model paths and script file paths to match the local installation and repository structure.
3. Open the SRAM schematic using Xschem or simulate the provided SPICE netlists directly using Ngspice.
4. Execute the corresponding automation scripts to reproduce the static characterisation, dynamic sizing sweep, sense amplifier optimisation and final nominal verification.

**Automation Scripts**

| Script | Purpose |
|---|---|
| `static_sweep.sh` | Static stability characterisation across 27 bitcell sizing configurations |
| `dynamic_sweep.sh` | Dynamic performance and energy analysis of shortlisted designs |
| `sa_sweep.sh` | Sense amplifier transistor sizing optimisation |
| `final_nominal.sh` | Bidirectional functional verification and final performance characterisation |

All reported results are obtained from schematic-level simulations under nominal operating conditions.

Future extensions include PVT characterisation, Monte Carlo mismatch analysis, physical layout, DRC, LVS, parasitic extraction and post-layout verification.

**Reproducibility Note:** The automation scripts were developed using the original local project directory structure. Thus if you want to reproduce this work you will probably need to modify the internal file paths and PDK model paths before executing the scripts. 


## 9. References

1. N. H. E. Weste and D. M. Harris, *CMOS VLSI Design: A Circuits and Systems Perspective*, 4th Edition, Pearson.

2. B. Razavi, [The StrongARM Latch — A Circuit for All Seasons](https://doi.org/10.1109/MSSC.2015.2418155), IEEE Solid-State Circuits Magazine, 2015.






