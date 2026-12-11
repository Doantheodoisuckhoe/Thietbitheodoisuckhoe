# Cross-check agent 04: mechanical stack-up and collisions (PCB v2.2)

Review only. No project file was changed apart from this report. Scratch scripts and dumps are in
`%TEMP%\claude\...\scratchpad\kt\a04\` (`dump.py`, `chk.py`, `dump.txt`).

Coordinates are in mm, measured from the board's top-left corner (KiCad coordinate minus 100,00), looking at the
top side. The board is 43,7 x 45,8 mm with 2 mm corner radii. "z" is height above the top copper (the board
occupies z -1,6 to 0).

## Method
- I read every footprint position, side, courtyard, F/B.Fab bounding box, PTH pad, rule area, via and tenting
  setting with KiCad 10 pcbnew (`dump.py`), then computed overlaps and gaps independently (`chk.py`).
- I ran `cong_cu/kiem_tra_kich_thuoc.py` read-only: 2598 conditions, 0 errors. That script checks only 2D plan
  overlaps. It has **no height (z) model**, no USB plug, and no display or AD8232 support check.
- Compared with v2.1, the only footprint change is J2 (pogo). Positions are otherwise the same, so the findings
  below also apply to v2.1.

## Plan-view geometry (confirmed from files)
| Item | Side | Extent x | Extent y | Height (source) |
|---|---|---|---|---|
| Battery 502030 (rule area "Pin", F.Fab) | top L0 | 4,10–24,60 | 4,50–34,50 | 5,5 + 1 mm foam (README/BOM) |
| XIAO body (footprint F.Fab) | top L0 | 25,60–43,40 | 0,80–21,85 | about 2,5 header + PCB + parts |
| XIAO USB-C stub (F.Fab) | top | 30,28–38,72 | 21,85–23,35 | receptacle face at y 23,35, centre x 34,5 |
| AD8232 module (fab) | top L1 | 0,03–28,03 | 0,00–35,0 | bottom at about 8,5 (or 11,0, see F1) |
| GC9A01 circle Ø38,1, centre (21,10; 19,25) | top L2 | 2,05–40,15 | 0,20–38,30 | "~11–12 mm" (README) |
| GC9A01 tab / pin row | top L2 | 9,65–32,55 | 33,25–45,60, pins y 43,95 | |
| U2 MAX30102 (fab) | bottom | 4,05–24,15 | 3,05–18,15 | about 3 (PCB + sensor), not measured |
| U3 CJMCU-30205 (fab) | bottom | 3,45–16,55 | 20,06–42,16 | about 2,4, not measured |
| J2 pogo body | bottom | 22,02–34,52 | 37,30–41,30 | 4,0 (measured, README) |
| Motor Ø10, centre (33,6; 29,5) | bottom | 28,6–38,6 | 24,5–34,5 | 2,7 |
| SW1 (fab, TẠM) | top | 37,10–44,70 | 37,20–43,30 | plunger 1,0 mm past the right edge |
| E3 RA pad (fab) / spring at (4,75; 40,10) | top | 0,70–8,80 | 35,25–44,95 | spring length not chosen |

## Findings

### F1 – Major: no z-budget, and the display may not clear the AD8232 (risk of a short)
- Confirmed from files: in plan view the AD8232 module (0–28 x 0–35) lies almost entirely under the display
  circle. Its own header pin tips RA/LA/RL at (20,95 / 18,41 / 15,87; 1,50) are 1,30 / 1,10 / 0,55 mm inside the
  circle. The left pin column (x 1,90) touches the circle edge (+0,15 mm at pin 7).
- Depends on real parts: the README/BOM say the AD8232 sits on an "~8,5 mm" header and the display is
  "~11–12 mm" above the board. The AD8232 stack then reaches PCB top 10,1 + parts/solder/pin tips ~1–1,5 =
  **~11,1–11,6 mm**. If the module's male header keeps its 2,5 mm plastic on top of an 8,5 mm female header, the
  module bottom is at 11,0 and its top at **~13,6–14 mm**. With either value, "display at 11–12 mm" gives zero or
  negative clearance under the display back. The display back carries the module's components/FPC and its
  GND/VCC pads, and the AD8232 pin tips carry the ECG/3V3/GND nets, so contact means a short.
- Fix (no PCB change needed): write a z-table in the README. Choose the AD8232 header combination and require
  display back ≥ AD8232 top + ≥1 mm (≈12,5–15 mm). Choose a long-pin 1x7 header length to suit. Trim the AD8232
  pin tips and put Kapton on the display back.

### F2 – Major: the round display is held only by one 1x7 pin row at its far edge
- Confirmed from files: U5 has only the 8 pads at y 43,95. The display centre is 24,7 mm away, and the far edge
  of the display (y 0,2) is 43,75 mm from the pin row. U5 has no other pad, hole or support. The board has no NPTH
  holes (README).
- A 38 mm display about 12–15 mm high, cantilevered on 7 thin pins, will flex at the solder joints with every
  touch or knock (fatigue, pin breakage). The AD8232 is better: 9 pins in an L shape, but its corner (28; 35) is
  still unsupported.
- Fix: add a spacer, foam or glue standoff between the display back and the AD8232 top (which also sets the F1
  gap), or support it from the case. The AD8232 mounting holes are at (1,9; 1,5), (26,16; 1,5), (1,9; 33,5) and
  (26,16; 33,5) on the board. The last one is over free board, so a glued spacer could go there.

### F3 – Major: a USB-C plug cannot reach the XIAO receptacle (programming / debug)
- Confirmed from files: the XIAO is at the top-right edge, but its USB-C faces **into** the board. The receptacle
  face is at y 23,35, 22,4 mm from the bottom edge. A plug overmold about 12 mm wide covers x 28,5–40,5. Top-side
  parts in that path, with distance from the receptacle face:
  - D5 SMA (overlaps 0,9 mm in x): 1,3 mm
  - D4 SMA (fully in path): 2,1 mm
  - D1 SMA: 2,9 mm
  - C3: 6,4 mm
  - R2: 9,0 mm
  - Q1: 9,6 mm
  - SW1: 13,9 mm
- Depends on real parts: receptacle centre z ≈ 2,5 (header) + ~1,0 (XIAO PCB) + ~1,6 ≈ 5,1. A 6,5 mm overmold
  then has its bottom at ≈1,85, while SMA diodes are 2,0–2,4 mm high (≈0,2–0,6 mm interference). SW1 (right-angle
  body ≈3,5+ mm) blocks any overmold longer than ~14 mm. Once the display is fitted, the plug cannot be angled
  upward, and the port is unreachable in a case.
- Charging is through pogo J2, so this is not Critical. However, flashing firmware after assembly needs USB,
  BLE DFU or the SWD pads under the XIAO. README step 11 already says "flash before fitting the display", but the
  plug may already be blocked once D4, D5 and SW1 are soldered. Check with the real cable before ordering the
  board. If it is blocked, keep a corridor of about 12 x 15 mm in front of the USB free of parts taller than
  ~1,5 mm, or define BLE DFU as the update path.
- The project rule (only 3 mm free below the USB) covers the receptacle stub, not the plug.

### F4 – Major (safety, already mitigated in README): the LiPo pouch rests on cut pin stubs
- Confirmed from files: 12 PTH joints lie fully inside the battery outline: U2 pads 1–8 at x 10,29–17,91,
  y 5,52 / 15,68, and U3 pads 4–8 at x 15,00, y 22,22–32,38. U3 pad 3 (15,00; 34,92) also overlaps the battery
  edge by 0,38 mm. Their solder joints are on the top side, because U2 and U3 are soldered from the top. The
  battery-area keepout blocks footprints only, not pads, tracks or vias: 37 vias and many F.Cu tracks are under
  the battery. The vias are tented (front/back = yes), which is OK.
- The README plan (cut flush, Kapton, 1 mm foam) is right. Treat it as mandatory, and also check that the case
  does not press the battery down. A pouch cell pressed onto 12 cut stubs is a puncture risk.

### F5 – Major (depends on real parts/case): the pogo is the tallest part on the skin side
- On the skin side: J2 body 4,0 mm (measured), motor 2,7, U2 ≈3 (estimate), U3 ≈2,4 (estimate), E1/E2 flush.
  If the case back is flat, the watch rests on the pogo. The PPG and temperature sensors would then sit about
  1–1,6 mm off the skin, and E1/E2 about 4 mm off.
- The README notes that E1/E2 need case features. The same applies to U2/U3: the case back needs openings or
  bosses that put U2 and U3 at or beyond the pogo plane. The alternative is to recess the pogo into the case wall.

### F6 – Major (wearability): estimated total thickness ≈ 22–25 mm before the case
- Estimate: pogo −5,6 (4,0 below the 1,6 mm board) → display top ≈ 16,7–19,2. Battery top ≈ 6,6. XIAO top
  ≈ 6,7 (USB). AD8232 top ≈ 11,1–14. Display back ≥ AD8232 top + 0,5–1. Display module ≈ 4,5 mm (back parts,
  PCB, LCD/backlight).
- This sum is about 22–25 mm, before case walls and lens. This follows from the 3-tier stack (battery → AD8232 →
  display), not from a layout error. It should be stated explicitly in the report/README, because "~11–12 mm" for
  the display hides it.

### F7 – Minor (depends on real XIAO / header): battery wires and the XIAO header
- If the XIAO is mounted on a standard 2,5 mm plastic header (the README spacer), the left header strip
  (x ≈ 25,6–28,1, y 2,4–20,2) is a 2,5 mm high wall between the battery and the space under the XIAO. Wires can
  enter only from the USB end (y > 20,2), and that end is next to D5 (x 25,8–29,4, y ≥ 23,45).
- The 2,5 mm gap must hold the BAT pad solder blobs, two wires (≈1 mm OD each) and C1/C2 (0805, up to 1,25–1,45 mm
  high, at x 28,5–32,7, y 13,4–16,8). Whether the BAT pads sit above C1/C2 depends on the real XIAO pad location,
  which has not been verified (README TODO 4).
- The XIAO left pin row (x 26,88) is under the AD8232. Put the header's **short** end up through the XIAO (tips
  ≈5,5 mm, 3 mm below the AD8232). The long end up would reach ≈8,5 mm and touch the AD8232 bottom.

### F8 – Minor: exposed PTH solder joints on the skin side next to E2
- XIAO pin 14 (+5V) at (26,88; 18,92) is 0,95 mm from the E2 fab outline (≈0,8 mm copper to copper), and
  U4.7–9 are 0,75–1,0 mm from the U3 outline.
- All PTH joints on the skin side (XIAO 14, AD8232 9, display 8, SW1 4, J2 2, M1 2) are bare metal under the case
  back. Cover them with Kapton or the case, so that only E1/E2 are exposed.

### F9 – Minor: E3 (RA) is 0,75 mm from the battery PCM end; the spring length is open
- Confirmed: battery bottom y 34,50, E3 copper top y 35,25. Kapton on the PCM is already in the README.
- If the RA contact is on the top face of the case, the spring must reach above the display top (≈17–19 mm by
  F6), which is long for a soldered spring pin. If the RA contact is on the side wall, the length is short. Decide
  this together with F1/F6.

### F10 – Minor: AD8232 corner over the rounded board corner
- The module corner (0,03; 0,0) is about 0,8 mm outside the R2 board corner, measured on the diagonal to the arc
  centre (2; 2). This is only relevant to the case inner wall (at z ≥ 8,5). The XIAO corner overhangs by 0,08 mm,
  which is negligible.

## Checked and OK (confirmed from files unless stated)
- **XIAO at the board edge:** body x 25,60–43,40 is 0,30 mm from the right edge; y starts at 0,80, so the antenna
  end is at the top edge. The antenna keepout x 28,1–40,9, y 0–4,6 is on both copper layers, with no tracks or
  vias. Battery to XIAO body gap = 1,00 mm.
- **Under the XIAO:** only C1 and C2 (0805), inside the 2,5 mm standoff. No SMD part is inside the battery
  outline.
- **D5 (SMA) under the AD8232:** 2,3 vs ≥ 8,5 mm, OK. AD8232 header pads are 1,40 mm from the battery outline.
  Battery top (≈6,6) is below the AD8232 bottom (≥8,5), a gap of ≈1,9 mm. XIAO top (≈6,7 at the USB, which is
  outside the AD8232 x-range anyway) is below the AD8232.
- **Pin tails on the skin side:** no PTH pad of another part is inside or within 0,75 mm of the U2, U3, E1 or E2
  fab outlines, the J2 body (≥1,85 mm, the display pins) or the motor circle. Recomputed independently with fab
  outlines, not courtyards.
- **Skin-side spacing:** J2 body to motor ≥2,75 mm, motor to E1 ≥2,8 mm, motor to E2 ≥2,1 mm (E2 x ≤26,5).
  M1 pads are 3,8 mm from the motor edge.
- **Display footprint:** the circle stays inside the board (x 2,05–40,15, y ≥0,20). The pin tab ends at y 45,60
  (board edge 45,8). The display does not cover SW1 (≥4,65 mm from the circle) or E3 (the RA spring is 7,45 mm
  from the circle edge and 4,9 mm from the tab outline; the E3 copper is 0,6 mm from the tab outline in plan).
  The RA spring has a clear vertical path, about 5 mm away from the AD8232 edge (y 35,05).
- **SW1 (TẠM) at the right edge:** the plunger goes 1,0 mm past the edge. Nothing tall is between SW1 and the
  edge. It is 0,8 mm from Q1's courtyard.
- **Other low parts:** D2, D3, R3, C3, R2, Q1, D1 and D4 under the display (≥11 mm) have no height issue.
- **J2 pins** at (27,00 / 29,54; 39,30) on the top side are under the display tab. Low tails are OK.
- **Vias:** tented on both sides.

## Summary
The project's 2D checks pass, and my independent plan-view checks agree with them: no PTH under skin-side
modules, J2, the motor or the electrodes; the display does not cover SW1 or E3; the XIAO is at the edge with the
antenna at the top.

The real risks are in the third dimension, which no script models:
- **F1:** the display back over the AD8232 has zero or negative clearance under the stated 8,5 / 11–12 mm numbers.
- **F2:** the display is cantilevered on one 1x7 row.
- **F3:** the inward-facing USB-C is blocked by D4, D5, D1 and SW1 and is unreachable once assembled.
- **F4:** the LiPo sits on 12 cut pin stubs.
- **F5:** the pogo (4 mm) protrudes further than the U2/U3 sensors.
- **F6:** total stack ≈ 22–25 mm.

None of these is a copper error. F1, F2, F4 and F6 need a written z-budget and spacers; F3 should be checked with
a real cable before ordering.
