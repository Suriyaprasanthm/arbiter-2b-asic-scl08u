# Rad-Hard Glitch-Filtered 2-Bit Bus Arbiter ASIC (`arbiter_2b` — SCL `OS0330`)

[![CI](https://github.com/Suriyaprasanthm/arbiter-2b-asic-scl08u/actions/workflows/rtl-sim.yml/badge.svg)](https://github.com/Suriyaprasanthm/arbiter-2b-asic-scl08u/actions/workflows/rtl-sim.yml)
![Technology](https://img.shields.io/badge/Foundry-SCL%200.8%C2%B5m%20CP8D-1b365d)
![Die Size](https://img.shields.io/badge/Die%20Size-1mm%20%C3%97%201mm%20(6--Pin%20DIP)-0f766e)
![DRC](https://img.shields.io/badge/KLayout%20DRC-0%20Violations-16a34a)
![LVS](https://img.shields.io/badge/LVS%20%26%20Connectivity-100%25%20Verified-16a34a)
![STA](https://img.shields.io/badge/OpenSTA-Max%2046.79ns%20%7C%20Min%204.69ns-2563eb)
![License](https://img.shields.io/badge/License-MIT-blue)

A **100% combinational, clockless, radiation-hardened 2-bit fixed-priority bus arbiter ASIC** (`arbiter_2b`) designed from **Verilog-2001 RTL → Icarus Verilog Verification → OpenLane/OpenROAD P&R → KLayout 6-pad 1×1 mm integration & physical signoff** on the **Semi-Conductor Laboratory (SCL) 0.8 µm CMOS Open-Source Digital PDK (`open_source_scl_cp8d`)**.

---

## Key Highlights

- **Clockless & Reset-Free Architecture**: `0` flip-flops, `0` clock tree, `0` external reset — eliminates clock-domain upsets and reset-line glitches.
- **4-Stage Fault-Tolerant Pipeline**:
  - **Stage 1 — Asymmetric Input EMI/Glitch Filter**: `req[i] & DELY00(req[i])` (`~20.2 ns` guard) rejects positive EMI transients shorter than `~20 ns`.
  - **Stage 2 — Heterogeneous 3-Lane TMR**: Three structurally diverse arbitration lanes (`arbiter_lane_and`, `arbiter_lane_nor`, `arbiter_lane_nand`) protected with `(* keep_hierarchy = "yes" *)` to prevent common-mode synthesis collapse.
  - **Stage 3 — Bitwise 3-of-3 Majority Voters (`tmr_voter_1b`)**: Masks any Single-Event Transient (SET) fault in a single arbitration lane.
  - **Stage 4 — Hardware Mutex Interlock & Break-Before-Make (BBM) Guard**: Cross-coupled interlock (`mutex_interlock_2b`) guarantees `grant != 2'b11`, followed by `~20.4 ns` `DELY00` asymmetric dead-time guard (fast turn-OFF `~1.1 ns`, delayed turn-ON `~21.5 ns`).
- **Full Silicon Signoff (`OS0330`)**:
  - **Core**: `26` standard logic cells (`5× AND200`, `4× DELY00`, `4× INVR00`, `4× NND200`, `4× NOR200`, `3× BUFF00`, `2× ORND00`) + `44` filler cells, core macro `374.4 × 374.4 µm`.
  - **Full Chip**: `1000 × 1000 µm` (`1 mm × 1 mm`), `6` SCL pads (`2× SPAD00`, `2× OTPD01`, `PVDD01`, `PVSS01`), `OS0330_SILICON_NUM` at `(838.5, 104.5)..(898.5, 374.5) µm` (`R90`), `0` DRC violations, and `100%` core + full-chip LVS match.
  - **Timing & Simulation**: OpenSTA max path `46.79 ns` (Slack `+53.21 ns` at `100 ns` virtual window), min path `4.69 ns`, WNS/TNS `0.00 ns`; `36/36` pre-layout RTL checks and `40/40` post-layout SDF checks (`0` mutex glitches, 10 ns EMI spike rejection & BBM dead-time verified).

---

## Visual Results & Layout

### 1. Full-Chip GDSII Layout (`1 mm × 1 mm`, Top Cell `OS0330`)
<p align="center">
  <img src="assets/01_chip_full_layout.png" width="48%" alt="Full Chip GDSII Layout"/>
  <img src="assets/02_os0330_silicon_number_detail.png" width="48%" alt="OS0330 Silicon Number Corner Detail"/>
</p>

### 2. Core Standard-Cell Placement & 4-Stage Architecture
<p align="center">
  <img src="assets/02b_arbiter_core_cells.png" width="44%" alt="Core Standard Cells & Routing"/>
  <img src="assets/03_architecture_diagram.png" width="54%" alt="4-Stage Fault-Tolerant Architecture Diagram"/>
</p>

### 3. Post-Layout SDF Simulation Waveform & OpenSTA / Cell Breakdown
<p align="center">
  <img src="assets/04_postlayout_waveform.png" width="51%" alt="Post-Layout SDF Waveform"/>
  <img src="assets/06_timing_and_cell_breakdown.png" width="47%" alt="OpenSTA Delay & Cell Distribution"/>
</p>

### 4. Official 6-Pin DIP CoB Package Pinout (`6 Pin_DIP_1mmX1mm.pdf`)
<p align="center">
  <img src="assets/05_package_pinout_6dip.png" width="90%" alt="Official 6-Pin DIP Package Pinout"/>
</p>

---

## Repository Structure

```text
arbiter-2b-asic-scl08u/
├── .github/                  # GitHub Actions RTL simulation + MD5 CI & issue/PR templates
├── assets/                   # High-resolution layout, architecture, waveform, STA & pinout PNGs
├── docs/                     # Technical Report (PDF/DOCX), Hardware Datasheet (PDF), Presentation (PPTX)
├── rtl/
│   └── arbiter_2b.v          # Synthesizable Verilog-2001 4-stage TMR + BBM bus arbiter RTL
├── tb/
│   ├── tb_arbiter_2b.v       # 36-check RTL + 40-check SDF EMI/BBM self-checking testbench
│   └── cp8d_dly_stub.v       # Behavioural ~20 ns DELY00 stub for standalone open-source RTL sim
├── scripts/
│   ├── openlane/             # config.json, pin_order.cfg, and OpenLane/OpenROAD TCL flow scripts
│   └── klayout/              # Full-chip padframe assembly (build_signoff_chip.py), DEF->GDS, LVS/DRC
├── layout/                   # Signoff GDSII (OS0330_arbiter_2b_02122026_v0.gds), DRC & MD5 checksum
└── reports/                  # OpenSTA timing, core/chip DRC/LVS logs, pre/post-layout simulation logs
```

---

## Quick Start (How to Use This Repo)

### 1. Run RTL Simulation (Icarus Verilog)
```bash
# Prerequisites: sudo apt install iverilog
mkdir -p /tmp/arbiter_sim
iverilog -g2001 -Wall -o /tmp/arbiter_sim/sim.vvp rtl/arbiter_2b.v tb/cp8d_dly_stub.v tb/tb_arbiter_2b.v
cd /tmp/arbiter_sim && vvp sim.vvp
```
Expected result: `SUMMARY: 36/36 checks passed (0 errors, 0 mutex glitches)`.

### 2. Inspect Signoff GDSII & Verify Checksum
```bash
cd layout
md5sum -c OS0330_arbiter_2b_02122026_v0_md5.txt
klayout OS0330_arbiter_2b_02122026_v0.gds
```

---

## Verification & Signoff Metrics Summary

| Stage / Metric | Verified Result | Artifact |
|---|---|---|
| **Technology / PDK** | SCL 0.8 µm CMOS (`open_source_scl_cp8d`) | [config.json](scripts/openlane/config.json) |
| **Die / Core Footprint** | `1.00 × 1.00 mm` chip (`374.4 × 374.4 µm` core macro) | [OS0330_arbiter_2b_02122026_v0.gds](layout/OS0330_arbiter_2b_02122026_v0.gds) |
| **Package** | 6-Pin DIP CoB (`9 × 11 mm`, `7.62 × 2.54 mm` pitch, `2 × 2 mm` DAP) | [Pinout Diagram](assets/05_package_pinout_6dip.png) |
| **Standard Cells** | `26` logic cells + `44` filler cells + `6` I/O & supply pads | [timing_report.txt](reports/sta/timing_report.txt) |
| **OpenSTA (`100 ns` ref)** | Max **`46.79 ns`** (Slack **`+53.21 ns`**), Min **`4.69 ns`**, WNS/TNS **`0.00 ns`** | [timing_report.txt](reports/sta/timing_report.txt) |
| **Pre-Layout RTL Sim** | **`36 / 36`** checks passed (`0` errors, `0` mutex glitches) | [prelayout_sim.log](reports/simulation/prelayout_sim.log) |
| **Post-Layout SDF Sim** | **`40 / 40`** checks passed (incl. `10 ns` EMI rejection & BBM dead-time) | [postlayout_sim.log](reports/simulation/postlayout_sim.log) |
| **KLayout DRC / LVS** | Core & Chip DRC **`0` violations**; Core & Full-Chip LVS **`Congratulations! Netlists match.`** | [OS0330_arbiter_2b_02122026_v0_drc.txt](layout/OS0330_arbiter_2b_02122026_v0_drc.txt) |

---

## Documentation Package (`docs/`)

- **[Full Technical Report (PDF)](docs/Arbiter_2B_Technical_Report.pdf)** & **[Word (DOCX)](docs/Arbiter_2B_Technical_Report.docx)** — End-to-end documentation covering fault-tolerant architecture, TMR design, OpenLane P&R, OpenSTA, SDF simulation, `OS0330` integration, and 6-pin DIP CoB packaging.
- **[Hardware Datasheet (PDF)](docs/Arbiter_2B_Datasheet.pdf)** — Electrical/timing specifications, truth table, EMI & BBM characteristics, 6-pin DIP pinout, and mechanical specifications.
- **[Project Presentation (PPTX)](docs/Arbiter_2B_Presentation.pptx)** — 10-slide presentation deck with layout renders, SDF waveforms, STA breakdown, and tape-out checklist.

---

## Author & Links

**Suriya Prasanth M** — B.E. Electronics Engineering (VLSI Design & Technology), K.S. Rangasamy College of Technology *(Vice President, VLSI Engineers and Developers Association · Member, S2S Club)*  
*Designed and verified for the SCL 0.8 µm Open-Source MPW Programme.*

- **Portfolio:** [suriyaprasanthm21-portfolio.web.app](https://suriyaprasanthm21-portfolio.web.app)
- **LinkedIn:** [linkedin.com/in/suriya-prasanth-m-794108313](https://www.linkedin.com/in/suriya-prasanth-m-794108313/)
- **GitHub Profile:** [@Suriyaprasanthm](https://github.com/Suriyaprasanthm)
- **Sister Tape-Out ASICs:** [Multi-Mode Serial FIR Filter (`mm_fir` — SCL `OS0021`)](https://github.com/Suriyaprasanthm/mm-fir-asic-scl08u) · [MicroNibble ALU (`MN-4` — SCL `OS0036`)](https://github.com/Suriyaprasanthm/micronibble-alu-asic-scl08u)
