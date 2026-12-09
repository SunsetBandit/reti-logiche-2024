# Hardware Data-Completion Module (VHDL)

Final project for the **Digital Logic Design** course (*Prova Finale di Reti Logiche*), Politecnico di Milano, A.Y. 2023/2024.

**Authors:** Andrea Gazzola, Guido Miglierina

A synthesizable hardware component, written in VHDL, that reads a sequence of values from memory, fills in missing values (zeros) with the last valid one, and gives each value a **credibility score** that shows how reliable it is.

---

## Problem

Think of a sensor that saves its readings to memory. If the sensor stops working for a while, it saves zeros, and those gaps make any later statistical analysis unreliable (the *missing values* problem).

The component goes through the sequence and does the following:

- if a value is **non-zero**, it keeps the value and sets its credibility to **31**;
- if a value is **zero**, it replaces it with the **last valid value** and sets its credibility to the previous credibility **minus 1**. Credibility never drops below 0;
- if the sequence **starts with zeros**, there is no valid value to copy yet, so those values stay 0 and their credibility is 0.

### Memory layout

The sequence starts at address `ADD` and has `K` words. Each word takes two consecutive memory cells: the value, then its credibility. The component overwrites both cells in place.

### Example

| | | | | | | | | | | | | | | |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Input values**  | 128 | 64 | 0  | 0  | 0  | 0  | 0  | 100 | 1  | 0  | 5  | 23 | 200 | 0  |
| **Output values** | 128 | 64 | 64 | 64 | 64 | 64 | 64 | 100 | 1  | 1  | 5  | 23 | 200 | 200 |
| **Credibility**   | 31  | 31 | 30 | 29 | 28 | 27 | 26 | 31  | 31 | 30 | 31 | 31 | 31  | 30 |

---

## Interface

| Port         | Direction | Width | Description                                        |
|--------------|-----------|-------|----------------------------------------------------|
| `i_clk`      | in        | 1     | Clock                                              |
| `i_rst`      | in        | 1     | Reset (returns the FSM to the initial state)       |
| `i_start`    | in        | 1     | Starts processing; must stay high until `o_done`   |
| `i_add`      | in        | 16    | Address of the first word of the sequence          |
| `i_k`        | in        | 10    | Number of words in the sequence                    |
| `o_done`     | out       | 1     | Goes high when the whole sequence has been processed |
| `o_mem_addr` | out       | 16    | Memory address                                     |
| `i_mem_data` | in        | 8     | Data read from memory                              |
| `o_mem_data` | out       | 8     | Data to write to memory                            |
| `o_mem_we`   | out       | 1     | Memory write enable                                |
| `o_mem_en`   | out       | 1     | Memory enable                                      |

When `o_done` goes high, `i_start` can be brought back low. The component then returns to its idle state and is ready for a new sequence, so several sequences can be processed one after another.

---

## Architecture

The top-level entity (`project_reti_logiche`) is built from **six modules**: five datapath modules and an FSM that controls them.

| Module          | Role |
|-----------------|------|
| `add_counter`   | Holds the current memory address (register `r0`). A mux selects the initial address or the previous address + 1. |
| `values`        | Checks whether the value just read is zero (`equals0`), stores the last valid value (`r1`) and outputs either the value read or the stored one. |
| `credibility`   | Stores the current credibility (`r2`) and outputs 31 for a valid value, or the previous credibility − 1 (never below 0) for a replaced one. |
| `seq_counter`   | Counts how many words are left (`r3`, loaded with `K`) and signals the end of the sequence. |
| `mux_8`         | Output mux that chooses whether a value or a credibility is written to memory. |
| `state_machine` | 8-state FSM that drives the register enables, the mux selects and the memory control signals. |

The modules are connected structurally, and each one is written in behavioural style. Almost every process corresponds to one hardware element (a register, a mux, an incrementer or decrementer). Keeping that one-to-one mapping made it easier to end up with a component that synthesizes cleanly.

### Finite State Machine

| State | Description |
|-------|-------------|
| `S0`  | Idle. Resets `r1` and `r2` and waits for `i_start = 1`. |
| `S1`  | Loads the start address (`r0`) and the sequence length `K` (`r3`). |
| `S2`  | Reads a value from memory and updates the counter of remaining words. |
| `S3`  | Stores the value read (`r1`) and its credibility (`r2`). |
| `S4`  | Writes the value to memory and moves the address forward. |
| `S5`  | Writes the credibility to memory and moves the address forward. |
| `S6`  | Brings write enable back low; goes back to `S2`, or to `S7` if the sequence is finished. |
| `S7`  | Raises `o_done` and waits for `i_start = 0`, then returns to `S0`. |

---

## Verification

The component passed **pre-synthesis (behavioural) and post-synthesis** simulation on these tests:

- the reference testbench provided by the course (`tb/project_tb.vhd`);
- a sequence that **starts with zeros**;
- a sequence made **only of zeros**;
- a long run of zeros in which the credibility **reaches 0** and stays there until a valid value arrives;
- the additional course testbenches for **several sequences in a row** and for **asynchronous reset**.

The design was synthesized with **Xilinx Vivado**.

---

## Repository structure

```
.
├── src/
│   └── project_reti_logiche.vhd   # VHDL source (all modules)
├── tb/
│   └── project_tb.vhd             # Example testbench (provided by the course)
├── docs/
│   └── report.pdf                 # Project report (Italian)
└── README.md
```

## Running the simulation

`tb/project_tb.vhd` is the example testbench provided by the course. It does the following:

1. generates a 20 ns clock and resets the component;
2. writes a 14-word scenario into a simulated 64 KB RAM, starting at address 1234;
3. starts the component and waits for `o_done`;
4. checks that memory is not written after `o_done`, that every value and credibility matches the expected output, and that the start/done handshake is correct.

To run it in **Vivado**, add `src/project_reti_logiche.vhd` as a design source and `tb/project_tb.vhd` as a simulation source, set `project_tb` as the top module, and run a behavioural or post-synthesis simulation. If the test passes, the simulation stops with the message `Simulation Ended! TEST PASSATO (EXAMPLE)`.

## Report

The full report (in Italian) is in `docs/report.pdf`. It includes the datapath schematic, the FSM diagram and the full test cases.
