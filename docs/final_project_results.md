# Asynchronous FIFO with Clock Domain Crossing (CDC)

## 1. Project Overview

This project implements and evaluates a parameterized Asynchronous FIFO
with Clock Domain Crossing (CDC) support using SystemVerilog RTL.

The FIFO enables data transfer between two independent clock domains:
- Write clock domain (`wr_clk`)
- Read clock domain (`rd_clk`)

The design uses Gray-coded pointers, two-flop synchronizers, independent
reset synchronization, and full/empty detection logic.

The project includes RTL development, functional verification,
CDC timing investigation, and physical implementation using the
OpenROAD Flow Scripts (ORFS) targeting the Sky130HD platform.

## 2. Design Architecture

The FIFO consists of the following main blocks:

| Module | Function |
|---|---|
| `async_fifo.sv` | Top-level FIFO integration |
| `fifo_mem.sv` | Dual-clock FIFO storage |
| `fifo_write_ptr.sv` | Write pointer generation |
| `fifo_read_ptr.sv` | Read pointer generation |
| `bin_to_gray.sv` | Binary-to-Gray conversion |
| `fifo_full.sv` | FIFO full detection |
| `fifo_empty.sv` | FIFO empty detection |
| `sync_2ff.sv` | Two-stage pointer synchronizer |
| `reset_sync.sv` | Reset synchronization for each clock domain |

### 2.1 FIFO Configuration

| Parameter | Value |
|---|---:|
| Data width | 8 bits |
| Address width | 4 bits |
| FIFO depth | 16 entries |
| Pointer width | 5 bits |
| Write clock period used in constraints | 10 ns |
| Read clock period used in constraints | 10 ns |
| Target technology | Sky130HD |

### 2.2 Clock Domain Crossing

The write and read pointer information crosses between independent
clock domains through two-stage synchronizers.

- Read pointer synchronization: read domain to write domain.
- Write pointer synchronization: write domain to read domain.
- Gray coding reduces the number of pointer bits that can change
  during a single increment.
- The second synchronizer stage supplies the synchronized pointer
  used by the destination-domain control logic.

The synchronizer registers are marked with the `ASYNC_REG` attribute
in RTL as an implementation hint.

### 2.3 Reset Architecture

The design uses separate reset synchronizers for the write and
read clock domains.

Reset assertion is asynchronous, while reset deassertion is
synchronized to the corresponding local clock.

The FIFO requires both clock domains to complete reset release
before normal transactions begin. The verification environment
waits for both domains to become ready before starting traffic.

## 3. Functional Verification

The design was verified using Icarus Verilog and SystemVerilog
testbenches.

The completed regression included the following tests:

| Testbench | Verification objective | Result |
|---|---|---|
| async_fifo_tb | Basic FIFO operation | PASS |
| async_fifo_full_tb | FIFO full condition | PASS |
| async_fifo_wrap_tb | Pointer wraparound | PASS |
| async_fifo_simultaneous_tb | Simultaneous read and write | PASS |
| async_fifo_reset_tb | Reset behavior | PASS |
| async_fifo_random_tb | Randomized transactions | PASS |
| async_fifo_random_v2_tb | Extended randomized transactions | PASS |
| async_fifo_coverage_tb | Functional coverage | PASS |
| async_fifo_boundary_tb | Boundary conditions | PASS |
| async_fifo_assert_tb | Assertion checks | PASS |
| async_fifo_random_multiseed_tb | Multi-seed randomized testing | PASS |

### 3.1 Regression Summary

- Total tests: 11
- Passed: 11
- Failed: 0

**Final functional regression result: ALL TESTS PASSED**

### 3.2 Stress Test Observations

The randomized stress test recorded the following coverage observations:

| Coverage observation | Count |
|---|---:|
| FULL observations | 627 |
| EMPTY observations | 21 |
| Partial occupancy samples | 8,094 |
| Overlapping read/write observations | 243 |
| Write pointer wraps | 6 |
| Read pointer wraps | 6 |

These are simulation observation counts, not formal coverage
percentages or unique scenario counts.

## 4. CDC Timing Analysis

The physical implementation was inspected to identify the
clock-domain relationship of the pointer synchronizers.

The routed clock-net mapping confirmed:

- Read pointer registers are clocked by the read clock domain.
- Read-to-write synchronizer stage 1 is clocked by the write clock.
- Write pointer registers are clocked by the write clock domain.
- Write-to-read synchronizer stage 1 is clocked by the read clock.

### 4.1 Synchronizer Stage 1 to Stage 2 Timing

Representative routed timing paths were checked.

| Path | Setup slack | Hold slack |
|---|---:|---:|
| Read-to-write synchronizer | +9.54 ns | +0.34 ns |
| Write-to-read synchronizer | +9.54 ns | +0.34 ns |

Both inspected stage-to-stage paths passed the reported setup
and hold checks.

### 4.2 CDC Constraints and Limitations

The SDC includes asynchronous clock-crossing exceptions and
attempted maximum-delay constraints for the pointer crossings.

However, OpenSTA reports `STA-1554` warnings for the pointer
source Q pins used in the maximum-delay constraints.

Although the pointer and synchronizer pin selectors were verified
and representative paths could be inspected manually, the
maximum-delay constraints have not been fully validated as
effective timing constraints.

Therefore, this project should not be described as having
complete CDC timing signoff.

A complete CDC signoff would require further validation of
the asynchronous crossings, synchronizer implementation,
inter-bit skew requirements, and reset-release behavior.

## 5. RTL-to-GDSII Physical Design

The design was implemented using:

- OpenROAD Flow Scripts (ORFS)
- Yosys synthesis
- OpenROAD physical implementation
- Sky130HD standard-cell platform
- KLayout-compatible GDSII output

The completed physical-design stages were:

1. RTL synthesis
2. Floorplanning
3. Global placement
4. Detailed placement
5. Clock-tree synthesis
6. Global routing
7. Detailed routing
8. Filler insertion and final physical-design processing
9. Final GDS generation

### 5.1 Final Physical Design Results

| Metric | Result |
|---|---:|
| Standard-cell area | 7,734.92 µm² |
| Core area | 16,583.40 µm² |
| Die area | 17,471.60 µm² |
| Core utilization | Approximately 47% |
| Setup WNS | +6.40631 ns |
| Hold WNS | +0.280294 ns |
| Setup TNS | 0 ns |
| Hold TNS | 0 ns |
| Read-clock Fmax | 278.265 MHz |
| Write-clock Fmax | 301.397 MHz |

The read clock is the limiting clock domain, with a reported
maximum frequency of approximately 278.265 MHz under the
configured timing assumptions.

The overall ORFS Fmax metric corresponds to the write-clock
domain and should not be confused with the limiting frequency.

### 5.2 Physical Design Checks

The final report recorded:

| Check | Result |
|---|---|
| Setup violations | 0 |
| Hold violations | 0 |
| Maximum slew violations | 0 |
| Maximum fanout violations | 0 |
| Maximum capacitance violations | 0 |
| Detailed routing final violations | 0 |

The detailed router reported zero final routing violations.

The final GDS file was generated successfully:

`orfs/results/sky130hd/async_fifo/base/6_final.gds`

Reported GDS file size: approximately 924 KB.

## 6. Power Analysis

The final ORFS report recorded the following power estimate:

| Power component | Value |
|---|---:|
| Internal power | 1.34228 mW |
| Switching power | 0.410282 mW |
| Leakage power | 0.000002676 mW |
| Total power | 1.75257 mW |

### 6.1 Power Estimation Limitations

The power result is preliminary and should not be treated as
a fully validated activity-based power measurement.

The VCD-based investigation identified incomplete direct
activity annotation. OpenSTA also reported that activity
propagation through registers did not converge within
the configured number of passes.

Consequently, the reported power value is retained as a
tool-generated estimate, not a definitive power result.

A more reliable estimate requires improved activity mapping
and successful activity propagation.

## 7. Final Results Summary

The project successfully demonstrates:

- Parameterized asynchronous FIFO RTL design.
- Binary and Gray-coded pointer architecture.
- Two-stage pointer synchronization.
- Independent reset synchronization for both clock domains.
- Full and empty detection.
- Functional verification using directed and randomized tests.
- Synthesis and physical implementation using Sky130HD.
- Final routed layout and GDSII generation.
- Setup and hold timing analysis.

### Final Status

| Project component | Status |
|---|---|
| RTL design | Completed |
| Functional regression | Passed: 11/11 |
| Reset synchronization | Implemented and tested |
| Synthesis | Completed |
| Placement | Completed |
| Clock-tree synthesis | Completed |
| Detailed routing | Completed |
| Final GDS generation | Completed |
| Representative synchronizer timing checks | Passed |
| Complete CDC signoff | Pending |
| Fully validated power analysis | Pending |

## 8. Conclusion

An asynchronous FIFO with Gray-coded pointer synchronization
and independent reset synchronization was implemented and
functionally verified.

All eleven tests in the completed regression passed.

The design completed the RTL-to-GDSII physical implementation
flow using the Sky130HD platform. The final implementation
achieved positive setup and hold slack, zero reported setup
and hold violations, and successful GDS generation.

The project also investigated the timing behavior of the
two-stage synchronizers in both clock domains.

Further work is required to validate the pointer-crossing
maximum-delay constraints, complete CDC signoff, and improve
VCD activity annotation for more reliable power estimation.

