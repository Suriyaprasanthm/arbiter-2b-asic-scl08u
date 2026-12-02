yosys read_liberty -lib $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib
yosys read_verilog $::env(DESIGN_DIR)/1_RTL/$::env(DESIGN_NAME).v
yosys hierarchy -top $::env(DESIGN_TOP_CELL_NAME)
yosys opt; yosys proc; yosys fsm; yosys opt; yosys memory; yosys opt
yosys techmap; yosys opt
yosys dfflibmap -liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib
yosys abc -liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib
yosys flatten
yosys opt_clean -purge

# --- tie-cell & buffer insertion ---
yosys setundef -zero
yosys hilomap -hicell VDDCON TIEHI -locell VSSCON TIELO
yosys insbuf -buf BUFF00 IN1 OUT1
# -----------------------------------

yosys stat -liberty $::env(PDK_ROOT)/$::env(PDK)/libs.ref/digital_cp8d/lib/cp8d_core_typ.lib
yosys write_verilog $::env(DESIGN_DIR)/4A_synthesis_netlist/$::env(DESIGN_NAME)_sys.v
yosys write_verilog $::env(DESIGN_DIR)/runs/RUN/results/synthesis/$::env(DESIGN_NAME)_sys.v
