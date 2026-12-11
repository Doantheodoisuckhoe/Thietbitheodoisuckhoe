# Cross-check agent 08 – notes / documentation consistency (PCB v2.2)

Review only. Nothing in the project was changed except this file. All checks were re-run on a scratch copy
(KiCad 10.0.7) or read straight from the files. Earlier reports were not used.

## Re-run results (scratch copy)

- `kicad-cli pcb drc --schematic-parity --severity-all`, with and without `--refill-zones`: **0 violations, 0 unconnected, 0 parity issues, 0 footprint errors**. Only ignored check: missing courtyard.
- `kicad-cli sch erc --severity-all`: **0 errors, 0 warnings**.
- `cong_cu/kiem_tra_kich_thuoc.py <copy>`: "43.7 x 45.8 mm = 2001 mm2; kiểm 2598 điều kiện, 0 lỗi". J2 pad 1 (127.00; 139.30), pad 2 (129.54; 139.30), body x 122.02..134.52, y 137.30..141.30.
- The regenerated BOM is byte-identical to `xuat/bom.csv`. The regenerated netlist matches `cong_cu/net.net` apart from date and tool lines.
- The re-exported Gerbers (9 layers) are identical to `xuat/gerber/` apart from date lines. The zip holds the same 14 files. All `xuat/*` files are newer than the .kicad_pcb file.

## Findings

No Critical or Major findings. All findings are Minor.

| # | Sev | Finding | Evidence |
|---|---|---|---|
| 1 | Minor | The battery size in the schematic disagrees with every other document | `.kicad_sch` line 5444 says "Pin 502030 (5 x 20 x 30 mm…" and line 9230 says "vùng 20 x 30 mm". README line 84, `bom_ngoai_mach.csv` line 2 and silk "20.5 x 30 x 5.5 mm" all say 5,5 × 20,5 × 30. |
| 2 | Minor | The schematic note A is out of date or repeats itself | `.kicad_sch` line 4582 says "D3=đèn nền TFT (pad 8)" and never says the pin is unused, while README line 48 says "không dùng". The same note says the I2C pull-ups come from the modules twice ("I2C không thêm điện trở kéo lên…" and "I2C kéo lên bằng điện trở trên module…"). |
| 3 | Minor | The TODO list (README §TODO) leaves out real open items | (a) The SDN check is open in the README module table (line 66, "đo SDN với 3,3 V") and in the schematic note E, but it is not in the TODO list. (b) The board has no screw holes, so it must be held by the case. v2.1 TODO 8 covered this and schematic block H still says it, but the v2.2 TODO list dropped it. (c) The stack heights (AD8232 header ~8,5 mm, display ~11–12 mm) were v2.1 TODO 6. They are still approximate ("~") and are no longer listed. (d) The pogo now sticks out ~4 mm on the skin side, and the case design for that is not listed. The items that are listed are correct: SW1 TẠM, M1 TẠM, RA spring, battery wires, pogo polarity, which pogo half, BLE range. Item 8 (I2C pull-ups) is correctly struck through. Item 1 of v2.1 (display pin order) is correctly closed. |
| 4 | Minor | The v2.1 folder is not "giữ nguyên, không sửa" in git (README line 7) | `git status` shows `M hardware/pcb_module_v2/dong_ho_module_v2.kicad_pro` with +346 lines (KiCad added default `erc` settings when the project was opened). It also shows an untracked `.kicad_prl` and `.history/`. The design content is unaffected. Suggest `git checkout` of that .kicad_pro. The same applies to `pcb_module/dong_ho_module.kicad_pro`. |
| 5 | Minor | The library-table descriptions are stale | `sym-lib-table` says "XIAO cắm header". `fp-lib-table` says "đế XIAO … pad hàn dây". The footprint name `XIAO_nRF52840_DeCam_…` says "socket", but its descr correctly says "hàn thẳng". |
| 6 | Minor | Some script comments do not match the code | `gen_pcb.py` line 122 says "0,8 mm ở chỗ chật", but every REFPOS entry is 1.0. `ap_quy_tac_xuong.py` line 20 has `PHIEN_BAN = ('v2.2','v2.2')`, which replaces the text with itself and does nothing (harmless). The same file, line 19, still has the comment "(bản 2.1)", which is only history. |
| 7 | Minor | The README claim "DRC 0 cảnh báo (kể cả lụa đè đồng / lụa chồng lụa)" is true, but it was checked with `min_silk_clearance = 0.0` | `.kicad_pro` line 152. Silk with no gap still passes. |
| 8 | Minor | `bom_ngoai_mach.csv` has no spacer for the XIAO | README step 3: "kê đệm ~2,5 mm". No spacer or standoff appears in the off-board BOM. |
| 9 | Minor | Labels overlap in the overlay picture `xuat/pcb_chong_tang_module.png` | "L0 XIAO (USB)" is drawn on top of "E1 LA", and "L0 SOS" is partly covered by a pad. Cosmetic only. |
| 10 | Minor | The README places the version text "v2.2 11/2026" in "Dải dưới pin" | It is actually at board (27.0; 42.3), to the right of the battery strip, between the J2 area and the display pin row. Trivial. |

## Checked and OK

- **Version 2.2 everywhere.** Schematic title block: "Dong ho suc khoe - module", 2026-11-17, rev 2.2, "Be mat ENIG". The PCB title block is the same. Gerber job Revision is 2.2. `lap_rap.pdf` (2 pages) and `so_do_nguyen_ly.pdf` show Rev 2.2, with no "2.1" text. Silk reads "v2.2 11/2026". The headers of all scripts, every file path (`dong_ho_module_v2_2.*`) and both READMEs say v2.2.
- **Board size.** Edge.Cuts is 43.7 × 45.8 mm with R2 corners.
- **Track and via figures.** Total track length 1045.3 mm (README: 1045). Vias: 78 (README: 78). v2.1 measured 1062.5 mm and 77 vias, which matches its README (1063 / 77). Track widths are 0.3 and 0.5 mm. Vias are 0.3/0.9 mm. Every PTH is 1.0/1.6 mm. Drill tools are only 0.3 and 1.0 mm. The NPTH drill file is empty, as the README says.
- **Every claimed v2.1 → v2.2 change is present in the PCB:**
  - J2 changed from `Pogo_2pad_P2.54_TAM` at (32.5, 37.5) to `Pogo_TuTinh_2pin_P2.54` at (27.0, 39.3) on the bottom. The body is 12.5 × 4 mm on Fab, CrtYd and Silk, with a "+" mark next to pad 1.
  - Reference designators moved from Fab (v2.1: all 23) to silk on the side the part sits on (v2.2: all 23). Each part still has a Fab `${REFERENCE}`.
  - Bottom silk: "SAC +" is now "SAC" inside the pogo body, "RL" moved next to E2, and "MAT DA" moved between U2 and E2.
  - The new pogo checks are in `kiem_tra_kich_thuoc.py` §6e.
  - The title block was added; v2.1 had none.
- **Nets and pin mapping are unchanged from v2.1.** All 28 nets and every pad-to-net assignment are identical; only J2's coordinates differ. The XIAO D0–D10/3V3/GND/5V mapping, U5 (1 RST=+3V3 … 7 VCC, 8 BLK=D3), U2, U3 and U4 holes 1–9, and the Q1/R1/R2/D1, D2/D3/R3 and D4/D5 polarities all match the README tables and the BOM descriptions.
- **Positions in the README layout section match the PCB:**
  - battery keep-out 4.1–24.6 × 4.5–34.5
  - antenna keep-out 28.1–40.9 × 0–4.6 on both layers (no tracks, vias or fill)
  - motor at (33.6, 29.5) with a bottom keep-out for tracks and vias
  - display centre (21.1, 19.25), pin row at y 43.95
  - U4 origin (1.9, 1.5), U2 (14.1, 10.6), U3 at x 15
  - E1 between the XIAO pin rows, E2 between U3 and the motor
  - J2 sits 0.7 mm below E2 and 1.85 mm above the display pins
  - SMD parts in the motor/power area are at y ≥ 25; D2, D3 and R3 are below the battery
- **Parts and BOM.** 23 footprints on the PCB equals 23 schematic symbols. `bom.csv` lists 20 parts; E1–E3 are `in_bom no`, as the README says. Reference, value and footprint agree between BOM and PCB for every part. The README silk list (top: C1–C3, R1–R3, D1–D5, Q1, U1, U4, U5, SW1, E3; bottom: U2, U3, E1, E2, J2, M1) matches the PCB. Step 1 of the assembly order lists all 12 SMD parts.
- **TẠM items are labelled consistently.** SW1 and M1 are marked TẠM in the footprint names, the BOM, both BOM files, the schematic descriptions, the README and the overlay legend.
- **File list.** Every file the README references exists: the lib footprints (10), `.kicad_sym`, every `xuat/*` output and the `cong_cu` scripts. The temporary files `lap_rap_tren/duoi.pdf` were removed, as the README instructs.
- **Script README.** `cong_cu/README.md` options (`--giu-day`) and default paths match the scripts. `kiem_tra_kich_thuoc.py` and `ve_chong_tang.py` only read files.
