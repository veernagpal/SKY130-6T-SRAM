
# SKY130 6T SRAM: Design and Optimisation

## Table of Contents

1. Project Overview
2. Design Objectives and Specifications
3. Tools and Technology
4. SRAM Architecture and Operation
   - 4.1 6T SRAM Bitcell
   - 4.2 Hold Operation
   - 4.3 Read Operation
   - 4.4 Write Operation
5. Analytical Transistor Sizing
   - 5.1 MOSFET Characterisation
   - 5.2 Read Stability Constraints
   - 5.3 Write Ability Constraints
   - 5.4 Initial Transistor Dimensions
6. Baseline Bitcell Characterisation
   - 6.1 Hold Static Noise Margin (HSNM)
   - 6.2 Read Static Noise Margin (RSNM)
   - 6.3 Write Trip Point (WTP)
   - 6.4 Dynamic Read Analysis
   - 6.5 Dynamic Write Analysis
   - 6.6 Minimum Write Pulse Width
7. Peripheral Circuit Design
   - 7.1 Precharge and Equalisation Circuit
   - 7.2 Wordline Driver
   - 7.3 Write Driver
   - 7.4 StrongARM Sense Amplifier
   - 7.5 Control Signals and Timing
8. Integrated Baseline Characterisation
   - 8.1 Complete SRAM Schematic
   - 8.2 Functional Verification
   - 8.3 Performance and Power Measurements
9. Control Timing Optimisation
   - 9.1 Sense Amplifier Enable Timing
   - 9.2 Read Wordline Pulse Width
   - 9.3 Write Enable Setup Time
   - 9.4 Write Wordline and Enable Pulse Widths
   - 9.5 Timing Optimisation Summary
10. Transistor Sizing Optimisation
    - 10.1 Design Space and Sweep Methodology
    - 10.2 Static Stability Analysis
    - 10.3 Shmoo Plots
    - 10.4 Design Filtering and Shortlisting
    - 10.5 Dynamic Performance and Power Analysis
11. Design Trade-off Analysis
    - 11.1 Comparison of Shortlisted Designs
    - 11.2 Stability Trade-offs
    - 11.3 Power, Performance and Area Trade-offs
    - 11.4 Design Recommendations Based on Priorities
    - 11.5 Final Bitcell Design Selection
12. Sense Amplifier Optimisation
    - 12.1 Optimisation Methodology
    - 12.2 Simulation Results
    - 12.3 Performance and Energy Trade-offs
    - 12.4 Final Sense Amplifier Configuration
13. Final Design and Characterisation
    - 13.1 Final Optimised Schematic
    - 13.2 Final Transistor Dimensions
    - 13.3 Final Control Timings
    - 13.4 Bidirectional Functional Verification
    - 13.5 Final Performance and Stability Metrics
14. Results and Benchmarking
    - 14.1 Design Optimisation Progression
    - 14.2 Baseline vs Optimised Design
    - 14.3 Comparison with Reference Designs
15. Reproducing the Results
    - 15.1 Environment Setup
    - 15.2 Repository Organisation
    - 15.3 Running the Simulations
16. Future Improvements
17. References

## 1. Project Overview

This project focuses on the design, characterisation and optimisation of a 6T SRAM cell using SKY130 CMOS technology, along with the peripheral circuits required for read and write operations.

The Implementation starts off with baseline characterisation, followed by:

- Control signal timing optimisation.
- Joint transistor sizing optimisation.
- Performance, power and stability trade-off analysis.
- Sense amplifier optimisation.
- Final functional verification.

This project was done with the aim to explore multiple design configurations and evaluates their suitability for different design priorities. The final design is selected to achieve a balance between performance, stability and power efficiency.

## 2. Design Objectives and Specifications

The primary objective of this project was to improve the performance and stability of a 6T SRAM cell while maintaining reasonable power consumption and area footprint.

The key design objectives kept in mind during the implementation process were:

- Reduce read and write delays.
- Improve read stability and write ability.
- Optimise transistor dimensions and timing of the control signal assertions.
- Evaluate competing design configurations and weigh their trade-offs.
- Select a final design based on our requirement.

### Design Specifications

| Parameter | Specification |
|---|---|
| Technology | SKY130 CMOS |
| Technology Node | 130 nm |
| SRAM Architecture | Single 6T bitcell |
| Supply Voltage | 1.8 V |
| Process Corner | TT (Typical-Typical) |
| Nominal Temperature | 27°C |
| Channel Length | 0.15 µm |
| Peripheral Circuits | Precharge Circuit, Wordline Driver, Write Driver and Sense Amplifier |
| Sense Amplifier | StrongARM Latch |
| Design Level | Transistor-level schematic |

## 3. Tools and Technology

The design, characterisation and optimisation are carried out using open-source Electronic Design Automation (EDA) tools and the SKY130 Process Design Kit (PDK).

| Tool / Technology | Purpose |
|---|---|
| SKY130A PDK | 130 nm CMOS technology and transistor models |
| Xschem | Transistor-level schematic design and SPICE netlist generation |
| Ngspice | DC and transient simulations, circuit characterisation and metric extraction |

### Simulation Automation and Data Processing

To automate the simulation and optimisation process, two scripting tools are used:

- **Bash:** Automates simulation runs, generates modified SPICE netlists, performs parameter sweeps and saves simulation outputs.
- **AWK:** A text-processing language, used to extract simulation results, perform numerical calculations, convert units, verify functionality and organise results into CSV files.

### Simulation Workflow

```mermaid
flowchart LR
    A["Xschem<br/>Schematic Design"] --> B["Bash<br/>Automation"]
    B --> C["Ngspice<br/>Simulation"]
    C --> D["AWK<br/>Data Processing"]
    D --> E["Design<br/>Optimisation"]
```

This workflow is used throughout timing optimisation, transistor sizing sweeps, sense amplifier optimisation and final circuit characterisation.

## 4. SRAM Architecture and Operation

### 4.1 6T SRAM Bitcell

A six-transistor (6T) SRAM cell stores one bit of information using two cross-coupled CMOS inverters and two access transistors. The cross-coupled inverters form a positive feedback loop that retains the stored data as long as the power supply is maintained.

<img width="500" height="375" alt="image" src="https://github.com/user-attachments/assets/f60ed1c0-4cce-4866-bd89-0986e9750d3d" />

*Figure 1: Conventional 6T SRAM bitcell.*

#### Transistor Classification

| Transistors | Type | Function |
|---|---|---|
| M1, M3 | NMOS | Pull-down (PD) |
| M2, M4 | PMOS | Pull-up (PU) |
| M5, M6 | NMOS | Access (AX) |

M1 and M2 form the left CMOS inverter, while M3 and M4 form the right CMOS inverter. The output of each inverter is connected to the input of the other, forming a bistable storage circuit.

#### Node and Signal Definitions

| Signal | Description |
|---|---|
| Q | Storage node |
| QB | Complementary storage node |
| BL | Bitline |
| BLB | Complementary bitline |
| WL | Wordline |
| VDD | Supply voltage |

The access transistors M5 and M6 are controlled by the wordline (WL). When WL is asserted, M5 connects QB to BLB, while M6 connects Q to BL, enabling read and write operations.

The SRAM cell operates in three fundamental modes: hold, read and write.

### 4.2 Hold Operation

During the hold operation, the wordline (WL) is held at logic 0, turning off the access transistors M5 and M6. This isolates the storage nodes Q and QB from the bitlines.

Consider the cell storing Q = 1 and QB = 0.

| Transistor | State |
|---|---|
| M1 | ON |
| M2 | OFF |
| M3 | OFF |
| M4 | ON |
| M5 | OFF |
| M6 | OFF |

M4 maintains Q at VDD, while M1 maintains QB at ground. The positive feedback between the two cross-coupled inverters reinforces the stored state.

The same mechanism applies when Q = 0 and QB = 1, with the transistor states reversed within the two inverters.

As long as the supply voltage is maintained, the cell retains its stored data without requiring periodic refresh.

### 4.3 Read Operation

Before a read operation, both bitlines (BL and BLB) are precharged to VDD. The precharge circuit is then disabled, and the wordline (WL) is asserted, turning on the access transistors M5 and M6.

Consider the cell storing Q = 1 and QB = 0.

- BL remains approximately at VDD since Q is already at logic 1.
- BLB begins discharging through the access transistor M5 and the pull-down transistor M1.
- A voltage difference develops between BL and BLB, which is detected and amplified by the sense amplifier to determine the stored data.

#### Read Disturb

During the read operation, the precharged BLB attempts to raise the voltage at QB through M5, while M1 attempts to maintain QB at ground.

This contention causes a temporary rise in the voltage at QB, known as **read disturb**.

For a successful read operation, the pull-down transistor M1 must be sufficiently strong relative to the access transistor M5 to prevent the stored data from being overwritten.

This introduces a fundamental sizing trade-off: increasing the pull-down transistor strength or reducing the access transistor strength generally improves read stability (while making write operation more difficult).

### 4.4 Write Operation

During a write operation, the precharge circuit is disabled, and the write driver forces the bitlines to complementary logic levels. The wordline (WL) is then asserted, turning on the access transistors M5 and M6.

Consider the cell initially storing Q = 1 and QB = 0. To write a logic 0 into Q:

- BL is driven to logic 0.
- BLB is driven to logic 1.
- M6 begins pulling Q towards ground, opposing the pull-up transistor M4.
- As Q decreases, M1 weakens and M2 begins conducting, raising QB.
- The positive feedback between the cross-coupled inverters reinforces this transition, eventually establishing Q = 0 and QB = 1.

Once the new state is established, WL is deasserted, isolating the cell from the bitlines and retaining the newly written data.

#### Write Ability

For a successful write operation, the access transistor M6 must be sufficiently strong to overcome the pull-up transistor M4 and initiate the state transition.

The ease with which the stored data can be overwritten is characterised using the **Write Trip Point (WTP)**.

Increasing the access transistor strength or reducing the pull-up transistor strength generally improves write ability (while making the read operation more difficult).

**This conflicting requirement between read stability and write ability forms the fundamental transistor sizing trade-off in a 6T SRAM cell.**

## 5. Analytical Transistor Sizing

The initial transistor dimensions are determined analytically based on the read stability and write ability requirements of the 6T SRAM cell.

Since transistor strength depends on both device dimensions and technology-specific characteristics, the SKY130 NMOS and PMOS devices are first characterised to extract their electrical parameters.

### 5.1 MOSFET Characterisation

DC simulations are performed in Ngspice to extract the effective threshold voltages and process transconductance parameters of the NMOS and PMOS devices.

#### Simulation Conditions

| Parameter | NMOS | PMOS |
|---|---:|---:|
| Width | 1 µm | 1 µm |
| Channel Length | 0.15 µm | 0.15 µm |
| Drain-to-Source Voltage | 0.05 V | −0.05 V |
| Process Corner | TT | TT |

A small drain-to-source voltage is applied while sweeping the gate voltage. The approximately linear portion of the resulting drain current characteristic above threshold is used for parameter extraction.

#### NMOS Characterisation

<img width="581" height="572" alt="image" src="https://github.com/user-attachments/assets/ae405063-f17a-496b-b09e-4061e3a5b805" />

*NMOS characterisation testbench designed in Xschem.*


<img width="720" height="656" alt="image" src="https://github.com/user-attachments/assets/9bf4c45b-c2a9-4a02-b1d8-f85d2e31727e" />

*NMOS drain current versus gate-to-source voltage at a drain-to-source voltage of 0.05 V.*

#### PMOS Characterisation

A similar characterization testbench was made for the PMOS and the following plot was obtained :

<img width="727" height="678" alt="Screenshot 2026-12-07 080116" src="https://github.com/user-attachments/assets/b73c75d5-cb4c-4d42-80c2-91cfbb8b2d9a" />

*PMOS drain current magnitude versus source-to-gate voltage at a source-to-drain voltage of 0.05 V.*

#### Parameter Extraction

The NMOS drain current in the linear region is approximated by:

$$
\displaystyle I_D = k_n' \frac{W}{L}
\left[
(V_{GS}-V_{TN})V_{DS}
-\frac{V_{DS}^{2}}{2}
\right]
$$

where:

- $k_n'=\mu_n C_{ox}$ is the process transconductance parameter.
- $V_{TN}$ is the threshold voltage.
- $W$ is the transistor width.
- $L$ is the channel length.

At a fixed drain-to-source voltage, the slope of the drain current characteristic is approximately:

$$
\displaystyle m=\frac{\Delta I_D}{\Delta V_{GS}}
$$

Differentiating the linear-region current equation with respect to the gate-to-source voltage gives:

$$
\displaystyle m=k_n'\frac{W}{L}V_{DS}
$$

Therefore, the process transconductance parameter is obtained as:

$$
\boxed{\displaystyle k_n'=\frac{mL}{WV_{DS}}}
$$

Rearranging the drain current equation gives the threshold voltage:

$$
\boxed{\displaystyle V_{TN}=V_{GS}-\frac{I_D}{m}-\frac{V_{DS}}{2}}
$$

The same extraction methodology is applied to the PMOS transistor using the magnitudes of its terminal voltages and drain current.

#### Extracted Parameters

| Parameter | NMOS | PMOS |
|---|---:|---:|
| Effective Threshold Voltage Magnitude | 0.75338 V | 0.75479 V |
| Effective Process Transconductance Parameter | 244.04 µA/V² | 49.61 µA/V² |

The ratio of the extracted process transconductance parameters is:

$$
\displaystyle \frac{k_n'}{k_p'}=\frac{244.04}{49.61}\approx4.92
$$

This indicates that as expected the NMOS transistor exhibits greater drive strength than a PMOS transistor of identical dimensions under the adopted linear-region approximation.


### 5.2 Read Stability Constraints

The read operation introduces a voltage disturbance at the storage node holding logic 0 due to contention between the access and pull-down transistors.

Consider the initial state Q = 1 and QB = 0, with both bitlines precharged to VDD.

When WL is asserted, a discharge path is established from BLB to ground through M5 and M1. The voltage developed at QB depends on the relative strengths of these two transistors.

#### Cell Ratio

The cell ratio (CR) is defined as the ratio of the pull-down transistor strength to the access transistor strength:

$$
CR=\frac{\beta_{PD}}{\beta_{AX}}
$$

where the transistor strength parameter is given by:

$$
\beta=k_n'\frac{W}{L}
$$

Since both transistors are NMOS devices with identical channel lengths, the cell ratio simplifies to:

$$
\boxed{CR=\frac{W_{PD}}{W_{AX}}}
$$

#### Analytical Estimation of Read Disturb

Let the disturbed voltage at QB be denoted by $V_X$.

Assuming the bitline remains approximately at VDD during the initial stage of the read operation:

| Parameter | Pull-down (M1) | Access (M5) |
|---|---|---|
| Gate-to-source voltage | VDD | VDD − VX |
| Drain-to-source voltage | VX | VDD − VX |
| Operating region | Linear | Saturation |

Using the long-channel MOSFET current equations, the pull-down current is:

$$
I_{PD}=\beta_{PD}
\left[
(V_{DD}-V_{TN})V_X-\frac{V_X^2}{2}
\right]
$$

The access transistor current is:

$$
I_{AX}=\frac{\beta_{AX}}{2}
(V_{DD}-V_X-V_{TN})^2
$$

Under the quasi-static approximation, the currents through the two transistors are equal:

$$
I_{PD}=I_{AX}
$$

Substituting the current expressions:

$$
CR\left[2(V_{DD}-V_{TN})V_X-V_X^2\right]=(V_{DD}-V_{TN}-V_X)^2
$$

Rearranging:

$$
V_X^2-2(V_{DD}-V_{TN})V_X+
\frac{(V_{DD}-V_{TN})^2}{1+CR}=0
$$

Solving the quadratic equation and selecting the physically relevant root:

$$
\boxed{
V_X=(V_{DD}-V_{TN})
\left(1-\sqrt{\frac{CR}{1+CR}}\right)
}
$$

This expression demonstrates that increasing the cell ratio reduces the voltage disturbance at the storage node.

#### Initial Cell Ratio Selection

Using the extracted NMOS threshold voltage from Section 5.1:

$$
V_{TN}=0.75338\ \mathrm{V}
$$

At the nominal supply voltage:

$$
V_{DD}=1.8\ \mathrm{V}
$$

The estimated read disturb for different cell ratios is:

| Cell Ratio | Estimated Read Disturb |
|---:|---:|
| 1.0 | 306.55 mV |
| 1.5 | 235.91 mV |
| 2.0 | 192.06 mV |
| 2.5 | 162.08 mV |
| 3.0 | 140.22 mV |

Although a higher cell ratio improves read stability, excessively weakening the access transistor can degrade write ability and bitline discharge performance.

Therefore, a cell ratio of approximately 1.5 is adopted as the initial design choice.

$$
\boxed{CR_{\mathrm{initial}}\approx1.5}
$$

**The final cell ratio is subsequently refined through transistor sizing optimisation.**


### 5.3 Write Ability Constraints

Unlike the read operation, where the access transistor must not overpower the pull-down transistor, the write operation requires the access transistor to overcome the pull-up transistor and initiate a change in the stored state.

Consider the cell initially storing Q = 1 and QB = 0. To write a logic 0, BL is driven to ground, BLB is driven to VDD, and WL is asserted.

The access transistor M6 attempts to discharge Q, while the pull-up transistor M4 attempts to maintain Q at VDD.

#### Pull-up Ratio

The pull-up ratio (PR) is defined as the ratio of the pull-up transistor strength to the access transistor strength:

$$
PR=\frac{\beta_{PU}}{\beta_{AX}}
$$

Substituting the respective transistor strength parameters:

$$
PR=\frac{k_p'(W_{PU}/L_{PU})}{k_n'(W_{AX}/L_{AX})}
$$

Since identical channel lengths are used:

$$
\boxed{PR=\frac{k_p'W_{PU}}{k_n'W_{AX}}}
$$

A smaller pull-up ratio generally improves write ability.

#### Analytical Write Condition

Let the voltage at Q during the write operation be denoted by $V_X$.

For the cell to switch, the access transistor must be capable of pulling Q below the switching threshold of the opposite inverter.

Initially assuming QB remains approximately at ground, the transistor operating conditions are:

| Parameter | Access (M6) | Pull-up (M4) |
|---|---|---|
| Gate-to-source voltage magnitude | VDD | VDD |
| Drain-to-source voltage magnitude | VX | VDD − VX |
| Device type | NMOS | PMOS |

Near the inverter switching threshold of 0.87 V, both transistors operate in the linear region under the adopted square-law approximation.

The access transistor current is:

$$
I_{AX}=\beta_{AX}\left[(V_{DD}-V_{TN})V_X-\frac{V_X^2}{2}\right]
$$

The pull-up transistor current magnitude is:

$$
I_{PU}=\beta_{PU}\left[(V_{DD}-|V_{TP}|)(V_{DD}-V_X)-\frac{(V_{DD}-V_X)^2}{2}\right]
$$

For the access transistor to overcome the pull-up transistor:

$$
I_{AX}>I_{PU}
$$

Substituting the transistor current expressions and rearranging:

$$
\frac{\beta_{AX}}{\beta_{PU}}>\frac{(V_{DD}-|V_{TP}|)(V_{DD}-V_X)-(V_{DD}-V_X)^2/2}{(V_{DD}-V_{TN})V_X-V_X^2/2}
$$

#### Numerical Estimation

Using the extracted MOSFET parameters and the approximately measured inverter switching threshold:

| Parameter | Value |
|---|---:|
| VDD | 1.8 V |
| VTN | 0.75338 V |
| Threshold voltage magnitude of PMOS | 0.75479 V |
| NMOS process transconductance parameter | 244.04 µA/V² |
| PMOS process transconductance parameter | 49.61 µA/V² |
| Inverter switching threshold | 0.87 V |

Evaluating the current inequality at the inverter switching threshold gives approximately:

$$
\frac{\beta_{AX}}{\beta_{PU}}>1.014
$$

For identical channel lengths:

$$
\frac{k_n'W_{AX}}{k_p'W_{PU}}>1.014
$$

Therefore:

$$
\frac{W_{AX}}{W_{PU}}>1.014\left(\frac{49.61}{244.04}\right)
$$

$$
\boxed{\frac{W_{AX}}{W_{PU}}>0.206}
$$

For an initial pull-up transistor width of 2 µm:

$$
W_{AX}>0.206\times2
$$

$$
\boxed{W_{AX}>0.412\ \mathrm{\mu m}}
$$

This provides an approximate lower bound for the access transistor width under the adopted analytical model.

**The access transistor width must therefore be selected to satisfy both the read stability and write ability requirements.**




