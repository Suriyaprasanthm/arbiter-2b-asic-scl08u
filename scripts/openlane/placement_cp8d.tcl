read_liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib

read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.tech/openlane/digital_cp8d/lef/tech_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/core_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/pads_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/corner_cp8d.lef

read_def "$::env(DESIGN_DIR)/runs/RUN/results/floorplan/$::env(DESIGN_NAME)_pdn.def"

catch {gui::clear_highlights}
set_thread_count 2

set_placement_padding -global -left 1 -right 1
global_placement -density $::env(PL_TARGET_DENSITY)
detailed_placement
check_placement -verbose

write_def "$::env(DESIGN_DIR)/runs/RUN/results/placement/$::env(DESIGN_NAME)_pl.def"
write_db "$::env(DESIGN_DIR)/runs/RUN/results/placement/$::env(DESIGN_NAME)_plcts.odb"
puts "Success: Placement completed."
