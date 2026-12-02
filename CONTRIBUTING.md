# Contributing

Contributions, documentation improvements, and additional testbenches are welcome.

1. Fork the repository and create a feature branch (`git checkout -b feat/my-change`).
2. Run the Icarus Verilog simulation and MD5 checks before opening a pull request:
   ```bash
   mkdir -p /tmp/fir_sim
   iverilog -g2001 -Wall -o /tmp/fir_sim/sim.vvp rtl/fir_top.v tb/tb_fir_top.v
   cd /tmp/fir_sim && vvp sim.vvp
   ```
3. Open a pull request using the repository PR template.
