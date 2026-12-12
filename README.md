# Asynchronous FIFO with Clock Domain Crossing (CDC)

## Project Overview

This project implements and verifies a parameterized
Asynchronous FIFO designed to transfer data safely
between two independent clock domains.

The FIFO uses Gray-code pointer synchronization,
two-flip-flop synchronizers, independent reset
synchronization, and full/empty detection logic.

The design is implemented in SystemVerilog and
evaluated through functional simulation and an
RTL-to-GDSII physical design flow using the
Sky130HD standard-cell platform.

## Key Features

- Independent write and read clock domains.
- Parameterized data width and FIFO depth.
- Binary and Gray-code pointer architecture.
- Two-stage synchronizers for pointer crossings.
- Synchronized reset release in each clock domain.
- Full and empty flag generation.
- Randomized and stress-based verification.
- Physical implementation using OpenROAD.

## Design Specifications

| Parameter | Value |
|---|---|
| HDL | SystemVerilog |
| Data Width | 8 bits |
| FIFO Depth | 16 entries |
| Pointer Width | 5 bits |
| Write Clock | 10 ns period |
| Read Clock | 14 ns period |
| Technology | SkyWater Sky130HD |
| Physical Design Flow | OpenROAD Flow Scripts |

## Architecture

The FIFO consists of the following functional blocks:

1. FIFO Memory — stores data using independent write
   and read clock interfaces.
2. Write Pointer — tracks the next write location.
3. Read Pointer — tracks the next read location.
4. Binary-to-Gray Converter — converts binary pointers
   into Gray-code pointers.
5. Two-Flip-Flop Synchronizers — transfer Gray-code
   pointers between clock domains.
6. Full Detection — prevents writes when the FIFO is full.
7. Empty Detection — prevents reads when the FIFO is empty.
8. Reset Synchronizers — provide synchronized reset
   deassertion in each clock domain.

## Clock Domain Crossing (CDC)

Binary pointers are converted into Gray code before
crossing clock domains.

Gray coding ensures that only one bit changes between
consecutive pointer values, reducing the risk of
inconsistent multi-bit sampling.

Each pointer crossing uses a two-stage synchronizer
in the destination clock domain.

## Verification

The design was verified using SystemVerilog testbenches
and Icarus Verilog simulation.

Verification included:

- Basic FIFO read and write operations.
- Full and empty boundary conditions.
- Pointer wraparound.
- Simultaneous read and write operations.
- Reset behavior.
- Randomized transactions with a reference scoreboard.
- Stress testing with independent clocks.

### Regression Summary

| Metric | Result |
|---|---:|
| Total Tests | 7 |
| Passed | 7 |
| Failed | 0 |
| Final Status | PASS |

The randomized scoreboard completed with zero
remaining transactions.

## Physical Design Results

The design was taken through an RTL-to-GDSII flow
using OpenROAD and the Sky130HD platform.

| Metric | Final Result |
|---|---:|
| Standard-cell Area | 7,734.92 µm² |
| Core Area | 16,583.40 µm² |
| Die Area | 17,471.60 µm² |
| Core Utilization | ~47% |
| Setup WNS | +6.406 ns |
| Hold WNS | +0.280 ns |
| Setup TNS | 0 |
| Hold TNS | 0 |
| Read Clock Fmax | 278.265 MHz |
| Write Clock Fmax | 301.397 MHz |
| Final GDS Size | 924 KB |

## Visual Results

### Final Layout

![Final FIFO Layout](docs/images/klayout_final_gds.png)

### GTKWave Simulation

![FIFO Stress Test Waveform](docs/images/gtkwave_fifo_stress.png)

### OpenROAD Physical Design

| Placement | Routing |
|---|---|
| ![Placement](docs/images/final_placement.webp) | ![Routing](docs/images/final_routing.webp) |

### Additional Physical Design Views

| Overall Layout | Congestion |
|---|---|
| ![Overall Layout](docs/images/final_all.webp) | ![Congestion](docs/images/final_congestion.webp) |

| IR Drop | Critical Timing Path |
|---|---|
| ![IR Drop](docs/images/final_ir_drop.webp) | ![Critical Path](docs/images/final_worst_path.webp) |

## Tools and Technologies

- SystemVerilog — RTL design.
- Icarus Verilog — functional simulation.
- GTKWave — waveform inspection.
- Yosys — RTL synthesis.
- OpenROAD — physical design implementation.
- Sky130HD — standard-cell technology platform.
- KLayout — GDSII layout visualization.
- Linux and Docker — development environment.

## Project Documentation

Detailed project documentation is available here:

- [Architecture](docs/architecture.md)
- [Verification Results](docs/verification_results.md)
- [Final Project Results](docs/final_project_results.md)

## Implementation Notes and Limitations

- Functional regression passed all seven included tests.
- Final detailed routing reported zero routing violations.
- Pointer-crossing timing constraints produced STA warnings.
- Complete CDC signoff has not been established.
- Power results are preliminary because VCD activity
  annotation was incomplete.

The implementation should not yet be considered
production-ready.

## Future Improvements

- Resolve and validate pointer-crossing timing constraints.
- Perform more comprehensive CDC analysis.
- Improve power activity annotation and estimation.
- Evaluate synchronizer placement and metastability margins.
- Extend verification with additional randomized scenarios.

## Project Status

RTL Design: Completed  
Functional Verification: Passed (7/7 tests)  
RTL-to-GDSII: Completed  
CDC Signoff: Pending Further Validation  
Power Analysis: Preliminary
