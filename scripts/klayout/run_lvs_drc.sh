#!/bin/bash
set -e

PROJECT_DIR="/home/suriya/OpenLane/designs/project_scl_cp8d/arbiter_2b"
PDK_ROOT="/home/suriya/PDK/SCL_0.8_PDK/digital_cp8d/Open_Source_SCL_0.8micron_PDK_digital/open_source_scl_cp8d/open_pdks"
PDK="scl_cp8d"
KLAYOUT_PATH="$PDK_ROOT/$PDK/libs.tech/klayout"

echo "=== STEP 1: Verilog to CDL Netlist Conversion ==="
python3 "$PROJECT_DIR/5_klayout/script/verilog2spice.py" \
    -spice "$PROJECT_DIR/5_klayout/lvs_drc/core_iolib_cp8d.cdl" \
    -verilog "$PROJECT_DIR/runs/RUN/results/routing/arbiter_2b_rt_pwr.v" \
    -output "$PROJECT_DIR/5_klayout/lvs_drc/arbiter_2b.cdl" \
    -pos_pwr VDD -neg_pwr GROUND -delimiter

echo "=== STEP 2: DEF to GDS Conversion ==="
cd "$PROJECT_DIR/5_klayout/script"
export PDK_ROOT PDK KLAYOUT_PATH
klayout -b -zz \
    -rd in_def="$PROJECT_DIR/runs/RUN/results/routing/arbiter_2b_rt.def" \
    -rd out_gds="$PROJECT_DIR/5_klayout/lvs_drc/arbiter_2b.gds" \
    -r def2gds.py

echo "=== STEP 3: Core LVS & DRC ==="
cd "$PROJECT_DIR/5_klayout/lvs_drc"
klayout -b \
    -rd input=arbiter_2b.gds \
    -rd top_cell=arbiter_2b \
    -rd schematic1=arbiter_2b.cdl \
    -rd report_lvs=arbiter_2b.lvsdb \
    -r "$KLAYOUT_PATH/tech/lvs/lvs.lylvs" 2>&1 | tee core_lvs.log

klayout -b \
    -rd input=arbiter_2b.gds \
    -rd report1=core_drc.txt \
    -r "$KLAYOUT_PATH/tech/drc/drc.lydrc" 2>&1 | tee core_drc.log

echo "=== STEP 4: Merging 1x1mm Pad Frame, IO Pads, Straps & Silicon Number (OS0330) ==="
cd "$PROJECT_DIR/5_klayout/script"
klayout -b -zz -r build_signoff_chip.py

echo "=== STEP 5: Full-Chip Signoff DRC & LVS (OS0330_arbiter_2b_02122026_v0.gds) ==="
cd "$PROJECT_DIR/5_klayout/lvs_drc"
klayout -b \
    -rd input=OS0330_arbiter_2b_02122026_v0.gds \
    -rd report1=OS0330_arbiter_2b_02122026_v0_drc.txt \
    -r "$KLAYOUT_PATH/tech/drc/drc.lydrc" 2>&1 | tee chip_top_drc.log

klayout -b \
    -rd input=OS0330_lvs_check.gds \
    -rd top_cell=OS0330 \
    -rd schematic1=OS0330_lvs_check.cdl \
    -rd report_lvs=OS0330.lvsdb \
    -r "$KLAYOUT_PATH/tech/lvs/lvs.lylvs" 2>&1 | tee full_lvs.log

md5sum OS0330_arbiter_2b_02122026_v0.gds > OS0330_arbiter_2b_02122026_v0_md5.txt

echo "=== VERIFICATION SUMMARY ==="
CORE_DRC=$(grep -c "<item>" core_drc.txt || true)
CHIP_DRC=$(grep -c "<item>" OS0330_arbiter_2b_02122026_v0_drc.txt || true)
echo "CORE DRC VIOLATIONS : $CORE_DRC"
echo "CHIP DRC VIOLATIONS : $CHIP_DRC"
cat OS0330_arbiter_2b_02122026_v0_md5.txt
grep -E "INFO :|ERROR :" core_lvs.log full_lvs.log || true
