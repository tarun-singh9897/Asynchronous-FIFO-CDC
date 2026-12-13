# Asynchronous FIFO Architecture

## 1. Introduction

The Asynchronous FIFO transfers data between two independent
clock domains: `wr_clk` and `rd_clk`.

The design uses binary pointers, Gray-coded pointer synchronization,
two-stage synchronizers, full/empty detection, and independent
reset synchronization.

## 2. Design Specifications

| Parameter | Value |
|---|---:|
| Data width | 8 bits |
| Address width | 4 bits |
| FIFO depth | 16 entries |
| Pointer width | 5 bits |
| Reset | Active-low `rst_n` |

The additional pointer bit distinguishes FIFO wraparound conditions.

## 3. Main RTL Modules

| Module | Responsibility |
|---|---|
| `async_fifo.sv` | Top-level integration |
| `fifo_mem.sv` | Dual-clock data storage |
| `fifo_write_ptr.sv` | Write pointer generation |
| `fifo_read_ptr.sv` | Read pointer generation |
| `bin_to_gray.sv` | Binary-to-Gray conversion |
| `fifo_full.sv` | Full detection |
| `fifo_empty.sv` | Empty detection |
| `sync_2ff.sv` | Two-stage pointer synchronization |
| `reset_sync.sv` | Reset synchronization |
## 4. Pointer and CDC Architecture

### Binary and Gray Pointers

The read and write pointers are maintained in binary form.
Each pointer is converted into Gray code before crossing
into the opposite clock domain.

Gray-code conversion:

`Gray = Binary ^ (Binary >> 1)`

Only one bit changes between consecutive Gray-code values.
This reduces the risk of inconsistent pointer sampling
during clock-domain crossing.

### Pointer Synchronization

Two independent two-stage synchronizers are used:

- Read pointer: `rd_clk` domain to `wr_clk` domain.
- Write pointer: `wr_clk` domain to `rd_clk` domain.

The first stage samples the asynchronous Gray pointer.
The second stage provides the synchronized pointer used
by the destination-domain control logic.

### Full and Empty Detection

The FULL logic compares the next write Gray pointer
against the synchronized read Gray pointer, with the
two most significant Gray bits inverted.

The EMPTY logic compares the next read Gray pointer
against the synchronized write Gray pointer.

These comparisons prevent writes when the FIFO is full
and reads when the FIFO is empty.
## 5. Memory Architecture

The FIFO uses a dual-clock memory module named `fifo_mem.sv`.

- Data width: 8 bits.
- Address width: 4 bits.
- Storage capacity: 16 entries.
- Writes are performed using `wr_clk`.
- Reads are performed using `rd_clk`.

A write occurs only when `wr_accept` is asserted.
A read occurs only when `rd_accept` is asserted.

The memory itself does not manage FIFO pointers or
full and empty conditions. These functions are handled
by the surrounding control logic.

The memory is not reset. This avoids unnecessary reset
circuitry. Data becomes meaningful after a valid read.

## 6. Reset Architecture

The design uses an active-low asynchronous external reset,
`rst_n`.

Two independent reset synchronizers are instantiated:

- `u_wr_reset_sync` for the write clock domain.
- `u_rd_reset_sync` for the read clock domain.

Each reset synchronizer asynchronously asserts reset
and synchronously deasserts it using a two-stage pipeline.

The local reset signals control the pointers, synchronizers,
and status logic in their respective clock domains.

Both clock domains must be running, and transactions
must wait until reset release has completed in both domains.
## 7. FIFO Write and Read Operations

### Write Operation

1. The write interface receives `wr_en` and `wr_data`.
2. The FULL flag is checked.
3. If the FIFO is not full and the write domain is ready,
   `wr_accept` becomes active.
4. The memory stores data at the current write address.
5. The binary write pointer increments.
6. The updated pointer is converted into Gray code.
7. The Gray pointer is synchronized into the read domain.

### Read Operation

1. The read interface receives `rd_en`.
2. The EMPTY flag is checked.
3. If the FIFO is not empty and the read domain is ready,
   `rd_accept` becomes active.
4. The memory reads data from the current read address.
5. The binary read pointer increments.
6. The updated pointer is converted into Gray code.
7. The Gray pointer is synchronized into the write domain.

A write is accepted only when the FIFO is not full.
A read is accepted only when the FIFO is not empty.

The two operations can occur independently because
the FIFO uses separate write and read clock domains.

## 8. CDC Implementation Considerations

### Synchronizer Implementation

The pointer synchronizers use two flip-flop stages
in each destination clock domain.

The RTL includes the `ASYNC_REG` attribute as an
implementation hint for synchronizer registers.

Gray coding reduces the possibility of multiple pointer
bits changing during a clock-domain crossing. The
two-stage synchronizer provides additional settling time
before the pointer is used by destination logic.

### Timing and Physical Design

The design was implemented using the Sky130HD platform
with the OpenROAD RTL-to-GDSII flow.

Both clock domains were constrained independently:
- Physical implementation write clock period: 10 ns.
- Physical implementation read clock period: 10 ns.
- Functional simulation uses independent 10 ns and 14 ns clocks.

Representative synchronizer stage-one to stage-two
setup and hold paths were checked.

### Design Limitations

The implementation has not been declared fully CDC
signoff-clean. Pointer-crossing max-delay constraints
produced STA warnings that require further investigation.

The power result is preliminary because VCD activity
annotation was incomplete and activity propagation
did not fully converge.

## 9. Architecture Summary

The asynchronous FIFO combines dual-clock memory,
binary and Gray-code pointers, two-stage synchronizers,
full/empty detection, and independent reset synchronizers.

This architecture supports data transfer between
independent clock domains while reducing CDC risks.
