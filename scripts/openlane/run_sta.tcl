read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.tech/openlane/digital_cp8d/lef/tech_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/core_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/pads_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/corner_cp8d.lef

read_liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib
read_verilog "$::env(DESIGN_DIR)/runs/RUN/results/routing/$::env(DESIGN_NAME)_rt_sim.v"
link_design $::env(DESIGN_TOP_CELL_NAME)

read_spef "$::env(DESIGN_DIR)/runs/RUN/results/spef/$::env(DESIGN_NAME)_rt.spef"

# Purely combinational constraints using virtual clock (100 ns = 10 MHz reference window)
create_clock -name VCLK -period $::env(CLOCK_PERIOD)
set_input_delay 0.0 -clock VCLK [all_inputs]
set_output_delay 0.0 -clock VCLK [all_outputs]
set_load 0.05 [all_outputs]

file mkdir "$::env(DESIGN_DIR)/runs/RUN/results/sta"
report_checks -path_delay min_max -format full_clock_expanded > "$::env(DESIGN_DIR)/runs/RUN/results/sta/timing_report.txt"
report_tns > "$::env(DESIGN_DIR)/runs/RUN/results/sta/tns_report.txt"
report_wns > "$::env(DESIGN_DIR)/runs/RUN/results/sta/wns_report.txt"
write_sdf "$::env(DESIGN_DIR)/runs/RUN/results/sta/$::env(DESIGN_NAME)_rt.sdf"
