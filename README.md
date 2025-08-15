# RTZ-NAND: Run-to-Zero Safety Core (Git-Ready)

This repository contains a **NAND-centric Run‑to‑Zero safety core** with two DUT flavors, testbenches,
FPGA demo top, Makefile targets, and a CI workflow. Ready to push to GitHub.

## Quick start
```bash
make clean && make sim_mvp    # build & run tests for MVP core
make clean && make sim_user   # build & run tests for the user-provided core
make wave                     # open waveform (if GTKWave installed)
```

## How to plot waveforms without GUI
```bash
pip install -r requirements-dev.txt
make sim_mvp            # or make sim_user
make plot               # writes sim/waves.png
```

## Change N at build time
```bash
make sim_mvp N=100
```

Artifacts:
- Log: `rtz.log` (MVP) / `rtz_user.log` (USER)
- Waveform: `sim/waves.vcd` (for both)

## Repo layout
```
.
├── LICENSE-CC0.txt
├── .gitignore
├── Makefile
├── README.md
├── src/
│   ├── ai_safety_chip_mvp_nand.v   # MVP core (Verilog, NAND-centric)
│   └── user_ai_safety_chip.v       # User-provided core (as-is)
├── sim/
│   ├── tb_rtz_safety.v             # Testbench for MVP core
│   ├── tb_from_user_code.v         # Testbench for user core
│   └── gtkwave.gtkw                # GTKWave profile (optional)
├── fpga/
│   └── fpga_top_demo.v             # Simple board-agnostic top
└── .github/workflows/sim.yml       # CI: iverilog + run both testbenches
```

## What you’ll see in tests
- **No commit without checks**
- **Commit is write-once** (point of no return)
- **Run-to-Zero**: counter reaches 0 in finite cycles (≤ N)
- **Zero-detect** asserts `emergency_stop` and `cycle_request`
- Optional **Guard (ε)** path triggers early termination on high activity

## Notes
- Verilog-only testbenches for maximum compatibility (no SystemVerilog required).
- FPGA implementations map logic to LUT/FF (NAND-only is *logical*, not physical).
- For ASIC flows, restrict standard-cell library to `NAND2/INV/DFF` and use OTP/eFuse for physical write-once commit.
