read_liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib

read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.tech/openlane/digital_cp8d/lef/tech_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/core_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/pads_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/corner_cp8d.lef

read_def "$::env(DESIGN_DIR)/runs/RUN/results/placement/$::env(DESIGN_NAME)_pl.def"

set_thread_count 1

set_global_routing_layer_adjustment metal1 0
set_global_routing_layer_adjustment metal2 0
set_routing_layers -signal metal1-metal2 -clock metal1-metal2

global_route -allow_congestion -verbose
detailed_route -output_drc "$::env(DESIGN_DIR)/runs/RUN/results/routing/drc.rpt" -verbose 1

# Insert fillers AFTER detailed_route so core rows have continuous N-well/power rails
filler_placement -prefix FILLER [list "FILLER1" "FILLER2" "FILLER3" "FILLER4" "FILLER5" "FILLER6"]

write_def "$::env(DESIGN_DIR)/runs/RUN/results/routing/$::env(DESIGN_NAME)_rt.def"
write_verilog -include_pwr_gnd "$::env(DESIGN_DIR)/runs/RUN/results/routing/$::env(DESIGN_NAME)_rt_pwr.v"
write_verilog -remove_cells {FILLER1 FILLER2 FILLER3 FILLER4 FILLER5 FILLER6 CORNER} "$::env(DESIGN_DIR)/runs/RUN/results/routing/$::env(DESIGN_NAME)_rt_sim.v"
