import os
import pya

PROJECT_DIR = "/home/suriya/OpenLane/designs/project_scl_cp8d/arbiter_2b"
FRAME_PATH = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/frame1mmx1mm.gds")
IOPAD_PATH = "/home/suriya/PDK/SCL_0.8_PDK/PadFrame_cp8d/Padframe_database/klayout/gds/io_pad_cp8d.gds"
CORE_PATH = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/arbiter_2b.gds")
SILICON_PATH = os.path.join(PROJECT_DIR, "Silicon_Number/OS0330.gds")
CORE_CDL_PATH = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/arbiter_2b.cdl")

OUT_SIGNOFF_GDS = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/OS0330_arbiter_2b_02122026_v0.gds")
OUT_SIGNOFF_TOP_GDS = os.path.join(PROJECT_DIR, "5_klayout/OS0330_arbiter_2b_02122026_v0.gds")
OUT_LVS_GDS = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/OS0330_lvs_check.gds")
OUT_LVS_CDL = os.path.join(PROJECT_DIR, "5_klayout/lvs_drc/OS0330_lvs_check.cdl")

# Pad slots in frame1mmx1mm.gds (mapped to 6-Pin DIP CoB per 6 Pin_DIP_1mmX1mm.pdf):
#   PAD1 (Bottom-Left,  DIP Pin 3): grant[0] (OTPD01)
#   PAD2 (Bottom-Right, DIP Pin 4): req[0]   (SPAD00)
#   PAD3 (Top-Right,    DIP Pin 6): grant[1] (OTPD01)
#   PAD4 (Top-Left,     DIP Pin 1): req[1]   (SPAD00)
#   PVDD01 (Left Edge,  DIP Pin 2): VDD
#   PVSS01 (Right Edge, DIP Pin 5): GROUND
SIGNALS = {
    ("B", 0): ("grant[0]", "OTPD01", 313.950, 313.000, 309.000, 392.250, 302.000),
    ("B", 1): ("req[0]",   "SPAD00", 516.750, 313.000, 309.000, 740.600, 302.000),
    ("T", 0): ("req[1]",   "SPAD00", 313.950, 685.400, 690.500, 390.600, 698.000),
    ("T", 1): ("grant[1]", "OTPD01", 516.750, 685.400, 690.500, 742.250, 698.000),
}


def u(val):
    v = int(round(val * 1000.0))
    if v % 5 != 0:
        raise ValueError(f"Coordinate {val} um ({v} nm) is not on 5 nm (0.005 um) grid!")
    return v


def box_um(x1, y1, x2, y2):
    lx, rx = min(x1, x2), max(x1, x2)
    by, ty = min(y1, y2), max(y1, y2)
    return pya.Box(u(lx), u(by), u(rx), u(ty))


def copy_cell_tree(src_layout, src_cell, dst_layout, rename_top=None):
    cell_map = {}

    def _copy(sc):
        if sc.cell_index() in cell_map:
            return cell_map[sc.cell_index()]
        name = rename_top if (rename_top and sc.cell_index() == src_cell.cell_index()) else sc.name
        existing = dst_layout.cell(name)
        if existing is not None:
            cell_map[sc.cell_index()] = existing
            return existing
        dc = dst_layout.create_cell(name)
        cell_map[sc.cell_index()] = dc
        for li in src_layout.layer_indices():
            info = src_layout.get_info(li)
            dli = dst_layout.layer(info.layer, info.datatype)
            dc.shapes(dli).insert(sc.shapes(li))
        for inst in sc.each_inst():
            sub_dc = _copy(inst.cell)
            dc.insert(pya.CellInstArray(sub_dc.cell_index(), inst.trans))
        return dc

    return _copy(src_cell)


def add_path_segments(region, pts, width=2.0):
    hw = width / 2.0
    for (x1, y1), (x2, y2) in zip(pts[:-1], pts[1:]):
        if abs(x1 - x2) < 1e-6:
            region.insert(box_um(x1 - hw, min(y1, y2) - hw, x1 + hw, max(y1, y2) + hw))
        elif abs(y1 - y2) < 1e-6:
            region.insert(box_um(min(x1, x2) - hw, y1 - hw, max(x1, x2) + hw, y1 + hw))
        else:
            raise ValueError(f"Non-orthogonal segment: {(x1, y1)} -> {(x2, y2)}")


def add_via_array(via_reg, avoid_reg, x1, y1, x2, y2, margin=0.65, pitch=3.50):
    xs = []
    x = x1 + margin + 0.75
    while x <= x2 - margin - 0.75 + 1e-6:
        xs.append(round(x / 0.005) * 0.005)
        x += pitch
    ys = []
    y = y1 + margin + 0.75
    while y <= y2 - margin - 0.75 + 1e-6:
        ys.append(round(y / 0.005) * 0.005)
        y += pitch
    placed = 0
    for vx in xs:
        for vy in ys:
            vb = box_um(vx - 0.75, vy - 0.75, vx + 0.75, vy + 0.75)
            if (pya.Region(vb) & avoid_reg).is_empty():
                via_reg.insert(vb)
                placed += 1
    assert placed > 0, f"Placed 0 vias in ({x1},{y1})..({x2},{y2})"
    return placed


def build_chip(include_logos=True):
    db = pya.Layout()
    db.dbu = 0.001

    db_frame = pya.Layout(); db_frame.read(FRAME_PATH)
    top_frame = db_frame.top_cell()
    db_iopad = pya.Layout(); db_iopad.read(IOPAD_PATH)
    db_core = pya.Layout(); db_core.read(CORE_PATH)
    top_core = db_core.top_cell()
    db_logo = pya.Layout(); db_logo.read(SILICON_PATH)
    top_logo = db_logo.top_cell()

    top = db.create_cell("OS0330")

    # 1. Copy frame top-level VDD/GROUND rings & boundary
    for li in db_frame.layer_indices():
        info = db_frame.get_info(li)
        if info.datatype == 7:
            continue
        dli = db.layer(info.layer, info.datatype)
        top.shapes(dli).insert(top_frame.shapes(li))

    pvdd_dst = copy_cell_tree(db_frame, db_frame.cell("PVDD01"), db)
    pvss_dst = copy_cell_tree(db_frame, db_frame.cell("PVSS01"), db)
    spad_dst = copy_cell_tree(db_iopad, db_iopad.cell("SPAD00"), db)
    otpd_dst = copy_cell_tree(db_iopad, db_iopad.cell("OTPD01"), db)

    if include_logos:
        scl_logo_dst = copy_cell_tree(db_frame, db_frame.cell("OS_SCL_logo$1"), db)
        si_logo_dst = copy_cell_tree(db_logo, top_logo, db, rename_top="OS0330_SILICON_NUM")

    side_slots = {"B": [], "T": []}
    pwr_insts = []
    for inst in top_frame.each_inst():
        cname = inst.cell.name
        b = inst.bbox()
        cx = (b.left + b.right) * 0.5 * db_frame.dbu
        cy = (b.bottom + b.top) * 0.5 * db_frame.dbu
        if cname == "OS_SCL_logo$1":
            if include_logos:
                top.insert(pya.CellInstArray(scl_logo_dst.cell_index(), inst.trans))
        elif cname in ("PVDD01", "PVSS01"):
            target = pvdd_dst if cname == "PVDD01" else pvss_dst
            top.insert(pya.CellInstArray(target.cell_index(), inst.trans))
            pwr_insts.append((cname, b.to_dtype(db_frame.dbu)))
        elif cname in ("ASPAD00", "SPAD00"):
            if cy < 310.0:
                side_slots["B"].append((cx, inst.trans))
            else:
                side_slots["T"].append((cx, inst.trans))

    for side in ("B", "T"):
        side_slots[side].sort(key=lambda item: item[0])
        assert len(side_slots[side]) == 2, f"Expected 2 pads on side {side}, got {len(side_slots[side])}"

    # 2. Place SPAD00 (inputs) & OTPD01 (outputs) and record bondpad centers
    pad_records = []
    m2_text_li = db.layer(10, 7)
    m1_text_li = db.layer(8, 7)

    for side in ("B", "T"):
        for idx, (_, trans) in enumerate(side_slots[side]):
            sig_name, pad_type, cx, cy, ch_y, px, py = SIGNALS[(side, idx)]
            pcell = spad_dst if pad_type == "SPAD00" else otpd_dst
            top.insert(pya.CellInstArray(pcell.cell_index(), trans))
            g_bond = trans * pya.Point(u(63.8), u(175.55))
            pad_records.append((sig_name, pad_type, cx, cy, ch_y, px, py, g_bond.x * db.dbu, g_bond.y * db.dbu))

    # 3. Place Silicon Number OS0330.gds (270x60 um, rotated 90 deg CCW -> 60x270 um)
    # Placed centered in Bottom-Right corner cavity (X=785.8..951.3, Y=48.7..430.0):
    # BBox = (838.500, 104.500)..(898.500, 374.500) -> >52 um clearance on all four sides!
    if include_logos:
        si_inst = top.insert(pya.CellInstArray(si_logo_dst.cell_index(), pya.Trans(pya.Trans.R90, u(898.5), u(104.5))))
        sb = si_inst.bbox().to_dtype(db.dbu)
        assert abs(sb.left - 838.5) < 1e-6 and abs(sb.bottom - 104.5) < 1e-6, f"Unexpected SN bbox: {sb}"

        # Verify frame bondpad openings (11/0) outside OS0330_SILICON_NUM match frame1mmx1mm exactly
        li11_frame = db_frame.find_layer(11, 0)
        li11_new = db.layer(11, 0)
        sn_mask = pya.Region(si_inst.bbox())
        reg_new_11 = pya.Region(top.begin_shapes_rec(li11_new)) - sn_mask
        reg_frm_11 = pya.Region(top_frame.begin_shapes_rec(li11_frame))
        xor_11 = reg_frm_11 ^ reg_new_11
        assert xor_11.is_empty(), f"Bond pad 11/0 XOR mismatch! area={xor_11.area()}"

    # 4. Instantiate intact arbiter_2b core macro at (0, 0) (DIE_AREA 312..686.4)
    core_dst = copy_cell_tree(db_core, top_core, db)
    top.insert(pya.CellInstArray(core_dst.cell_index(), pya.Trans(0, 0)))

    core_via_li = db_core.find_layer(9, 0)
    existing_vias_avoid = pya.Region(top_core.begin_shapes_rec(core_via_li)).sized(u(1.60))

    m1_reg = pya.Region()
    via_reg = pya.Region()
    m2_reg = pya.Region()

    # 5A. Power Straps:
    # Left PVDD01 -> Core VDD M2 ring & M1 followpin
    m2_reg.insert(box_um(295.0, 480.0, 344.5, 540.0))
    m1_reg.insert(box_um(295.0, 503.5, 344.5, 510.5))

    # Right PVSS01 -> Core GROUND M2 ring & M1 followpin (crosses under Core VDD M2 ring on M1)
    m1_reg.insert(box_um(636.0, 524.0, 688.0, 540.0))
    m2_reg.insert(box_um(676.0, 520.0, 705.0, 544.0))
    add_via_array(via_reg, existing_vias_avoid, 636.0, 524.0, 650.5, 540.0)
    add_via_array(via_reg, existing_vias_avoid, 676.0, 524.0, 688.0, 540.0)

    # 5B. 4 Signal Routes (non-crossing, pure M2)
    for sig_name, _, cx, cy, ch_y, px, py, bx, by in pad_records:
        add_path_segments(m2_reg, [(cx, cy), (cx, ch_y), (px, ch_y), (px, py)], width=2.0)
        top.shapes(m2_text_li).insert(pya.Text(sig_name.upper(), u(bx), u(by)))

    # Power labels matching frame1mmx1mm (M1) + M2 pad labels
    top.shapes(m1_text_li).insert(pya.Text("VDD", u(249.695), u(628.335)))
    top.shapes(m1_text_li).insert(pya.Text("GROUND", u(16.375), u(626.290)))
    for pwr_name, b in pwr_insts:
        net_lbl = "VDD" if pwr_name == "PVDD01" else "GROUND"
        top.shapes(m2_text_li).insert(pya.Text(net_lbl, round(b.center().x / 0.005) * 5, round(b.center().y / 0.005) * 5))

    top.shapes(db.layer(8, 0)).insert(m1_reg.merged())
    top.shapes(db.layer(9, 0)).insert(via_reg)
    top.shapes(db.layer(10, 0)).insert(m2_reg.merged())

    return db, top, pad_records


def write_lvs_cdl(pad_records):
    with open(CORE_CDL_PATH, "r") as f:
        core_lines = f.readlines()

    core_ports = []
    body_lines = []
    for line in core_lines:
        s = line.strip()
        if s.upper().startswith(".INCLUDE"):
            continue
        if s.upper().startswith(".SUBCKT ARBITER_2B"):
            raw_ports = s.split()[2:]
            seen = set()
            core_ports = []
            for p in raw_ports:
                if p not in seen:
                    seen.add(p)
                    core_ports.append(p)
            body_lines.append(f".SUBCKT ARBITER_2B {' '.join(core_ports)}")
            continue
        body_lines.append(line.rstrip("\n"))

    sig_names = [rec[0].upper() for rec in pad_records]
    top_ports = ["VDD", "GROUND"] + sig_names

    lines = [
        "* Top-level OS0330 LVS CDL (arbiter_2b core + 2x SPAD00 + 2x OTPD01 + PVDD01 + PVSS01)",
        ".INCLUDE core_iolib_cp8d.cdl",
        "",
    ]
    lines.extend(body_lines)
    lines.append("")
    lines.append(f".SUBCKT OS0330 {' '.join(top_ports)}")

    core_conns = []
    for p in core_ports:
        if p in ("VDD", "GROUND"):
            core_conns.append(p)
        else:
            core_conns.append(f"CORE_{p}")
    lines.append(f"XARBITER_2B {' '.join(core_conns)} ARBITER_2B")

    for idx, rec in enumerate(pad_records):
        sig = rec[0].upper()
        ptype = rec[1]
        if ptype == "SPAD00":
            lines.append(f"XPAD_{idx} GROUND {sig} CORE_{sig} VDD SPAD00")
        else:
            lines.append(f"XPAD_{idx} GROUND {sig} VDD CORE_{sig} OTPD01")

    lines.append("XPVDD_0 VDD GROUND PVDD01")
    lines.append("XPVSS_0 GROUND VDD PVSS01")
    lines.append(".ENDS OS0330")
    lines.append("")

    with open(OUT_LVS_CDL, "w") as f:
        f.write("\n".join(lines))
    print(f"Wrote LVS CDL: {OUT_LVS_CDL}")


if __name__ == "__main__":
    db_signoff, top_s, recs = build_chip(include_logos=True)
    db_signoff.write(OUT_SIGNOFF_GDS)
    db_signoff.write(OUT_SIGNOFF_TOP_GDS)
    print(f"Wrote Signoff GDS: {OUT_SIGNOFF_GDS}, top={top_s.name}, bbox={top_s.bbox().to_dtype(db_signoff.dbu)}")

    db_lvs, top_l, _ = build_chip(include_logos=False)
    db_lvs.write(OUT_LVS_GDS)
    print(f"Wrote LVS GDS:     {OUT_LVS_GDS}, top={top_l.name}, bbox={top_l.bbox().to_dtype(db_lvs.dbu)}")

    write_lvs_cdl(recs)
