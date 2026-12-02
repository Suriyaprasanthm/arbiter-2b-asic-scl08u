read_liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib

read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.tech/openlane/digital_cp8d/lef/tech_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/core_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/pads_cp8d.lef
read_lef $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lef/corner_cp8d.lef

read_def "$::env(DESIGN_DIR)/runs/RUN/results/floorplan/$::env(DESIGN_NAME).def"

add_global_connection -net VDD -pin_pattern VDD -power
add_global_connection -net GROUND -pin_pattern GROUND -ground
global_connect

set_voltage_domain -name CORE -power VDD -ground GROUND
define_pdn_grid -name "Core_1" -voltage_domain CORE -pins "metal2"
set_pdnsim_net_voltage -net VDD -voltage 5.0
set_pdnsim_net_voltage -net GROUND -voltage 0.0

add_pdn_stripe -grid "Core_1" -layer metal1 -width 7.0 -followpins -extend_to_core_ring
add_pdn_connect -grid "Core_1" -layers {"metal1" "metal2"}

# Compact 15um rings + 3um spacing + 8um offset stay strictly inside DIE_AREA (315..685)
add_pdn_ring -grid "Core_1" -layer {"metal1" "metal2"} -widths "15 15" -spacings "3 3" -core_offsets "8 8"

pdngen

write_def "$::env(DESIGN_DIR)/runs/RUN/results/floorplan/$::env(DESIGN_NAME)_pdn.def"
