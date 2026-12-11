# Agent 10 – adversarial "will this need a wire?" assembly review, PCB v2.2

Review only. No project file was changed except this report. Scratch copies and scripts:
`C:\Users\Admin\AppData\Local\Temp\claude\d17f97cdf0645e21\146effb1-a1ab-4727-ac0b-cc421e77fe87\scratchpad\kt\a10`.
Coordinates are KiCad board coordinates (board = x 100.0–143.7, y 100.0–145.8; README coordinate = KiCad − 100).

## What I re-ran myself (did not trust earlier results)

- `kicad-cli sch erc --severity-all` on a scratch copy: 0 violations.
- `kicad-cli pcb drc --schematic-parity --severity-all` on a scratch copy: 0 DRC, 0 unconnected, 0 parity issues.
- Netlist exported from the schematic and pad/net/courtyard/Fab dump from pcbnew (dump.txt, bb.py, via.py in scratch).
- All 13 multi-pad nets and 5 `unconnected-*` single pads checked against the module pin lists.

## Findings

### F1 – Major – USB-C plug probably cannot be inserted after step 7 (needed for "flash firmware before display", step 11)
- Confirmed from files: the XIAO USB-C points into the board (U1 Fab overhang x 130.23–138.77, y 121.8–123.4).
  Directly in front of it on the top side: D4 SMA (courtyard x 130.06–137.15, y 125.2–128.8, ~1.8 mm from the
  receptacle), D1 SMA (x 137.41–141.0, y 125.1–132.2), D5 SMA (x 125.8–129.4, y 123.5–130.5), and SW1 6×6 body
  (x 137.1–143.2, y 137.2–143.3). The only keep-out is 3 mm in front of the USB-C.
- Depends on real parts: with the 2.5 mm stand-off, the receptacle centre is ≈ 2.5 + ~1.0 (XIAO PCB) + 1.6 ≈ 5.1 mm
  above the board. A normal overmold (≥ 6 mm thick, 8–12 mm wide, ≥ 14 mm long) has its underside at ≈ 2 mm → it hits
  D4 (SMA ≈ 2.0–2.4 mm tall), its edges reach D1/D5, and any overmold longer than ≈ 13.8 mm hits SW1.
- Consequence: after step 7 the XIAO may be unprogrammable without desoldering SW1/D4, and there is no other
  programming path (SWD pads are on the XIAO underside, covered). Cable charging is not affected (pogo J2).
- Fix/mitigation: flash and test the XIAO before step 3 or before step 7, and test with the actual cable; or add BLE
  OTA DFU to firmware; or move D4/D1 out of the plug path (they are not required to be there) and keep ≥ 20 mm × 12 mm
  free in front of the USB-C up to SW1.

### F2 – Major – Battery leads: step 2 forces either a live LiPo during all soldering or a hidden splice
- Confirmed from README step 2: battery wires are soldered to the XIAO BAT+/BAT- underside pads before the XIAO is
  mounted, and the battery itself is only placed in step 9. A 502030 has its leads attached to its PCM, so either
  (a) the battery hangs on the XIAO, live, through steps 3–8 (soldering U2/U3 joints inside the battery footprint,
  flush-cutting pins, soldering J2/SW1/M1 with the board powered), or (b) separate leads are used and spliced to the
  battery leads later – an extra joint that README does not describe (`chưa nối pin` hints at this).
- Also: no connector/switch, so the battery can never be disconnected or replaced without removing the XIAO
  (14 pins) – and to reach the battery you must first remove the soldered display and the AD8232.
- Depends on real part: README TODO 4 already notes lead length (my estimate PCM end ≈ (118,134.5) → enter under
  XIAO at the USB end (y 121.8) → BAT pads ≈ 22–32 mm, longer than the 15–25 mm assumed).
- Note: if the XIAO is mounted on a standard header whose 2.5 mm plastic strip is the stand-off, the plastic walls off
  both pin rows; the leads can only exit at the USB end (open, x 126.9–142.1) – route past D5 (x 125.8–129.4), not
  between pins.
- Fix: state the procedure explicitly (option b with heat-shrink, splice placed beside the battery, not under the
  AD8232 header pins), or keep the battery disconnected (tape the PCM leads) until step 9 and solder its leads to the
  pre-tinned extension leads then.

### F3 – Major (depends on real parts) – vertical stack AD8232 / display / XIAO pin tails is not closed
- Confirmed from files: AD8232 outline x 99.98–128.08, y 99.95–135.05; display circle x 102.0–140.2, y 100.15–138.35;
  they overlap almost completely. XIAO left pin row (x 126.88, y 103.68–118.92) and one AD8232 mounting hole
  (126.16, 101.5) sit under the AD8232 outline.
- Depends on measurement: "AD8232 ~8.5 mm" + PCB 1.6 + parts ~1 mm → AD8232 top ≈ 11.1 mm before pin tails; if a
  female 8.5 mm header plus a male header with its 2.5 mm plastic is used (BOM option) the module bottom is at ≈ 11 mm
  and its top at ≈ 13.6 mm. The display is specified at "~11–12 mm" and the GC9A01 board has parts on its back. In
  either case the display at 11–12 mm collides with the AD8232. A standard XIAO header (6 mm long side) also puts the
  XIAO pin tips at ≈ 8.5 mm, i.e. touching the AD8232 underside – README only says to cut the XIAO pins on the skin
  side.
- Fix: write a height budget (board → battery+foam → AD8232 bottom → AD8232 top incl. cut tails → display back parts
  → display) with measured values; specify the AD8232 header type (long male pins, no female socket, or female socket
  and bare module pins) and the display header length to match (likely ≥ 13–14 mm); add "cut XIAO pin tails flush on
  the XIAO top side, Kapton on the AD8232 underside over x 125–128".

### F4 – Minor (depends on part) – AD8232 SDN left unconnected, no fallback
- Confirmed: U4.9 SDN at (101.9, 124.233) has no net; nearest +3V3 pad is U4.5 at (101.9, 114.073), 10 mm away.
  If the module has no pull-up (README: "đo SDN"), the only fix is a bodge wire – which the no-wire rule forbids.
- Many red AD8232 boards work with SDN open, so likely OK, but the board offers no zero-wire fallback.
- Suggestion: add a solder-jumper/0 Ω pad from U4.9 to +3V3, or to XIAO D3 (U1.4) which is free in practice (TFT_BLK
  goes to a pad with no pin on the 7-pin display) – that also gives software shutdown.

### F5 – Minor (depends on part) – AD8232 orientation statement is ambiguous
- `kich_thuoc.py` says the pads are "nhìn từ mặt linh kiện … (module úp lên trên mạch, chân cắm xuống)". "úp" can
  read as face-down. The footprint is not mirrored, so it is only correct if the module sits component side UP
  (which also matches "remove the 3.5 mm jack" to clear the display). If the module is mounted face down, the
  L-shaped 3+6 pattern will not fit at all (column on the wrong side). Recommend: say "mặt linh kiện hướng lên" and
  dry-fit the module on a 1:1 print of F.Cu before ordering.

### F6 – Minor – BOM/README offers "header cái 1×9"
- Confirmed: the 9 holes are an L (3 in row y = 101.5, x 115.87–120.95; 6 in column x = 101.9, y 111.5–124.2). A 1×9
  cannot be used; only 1×3 + 1×6 (or cut pieces). Fix the wording in README §BOM and `bom_ngoai_mach.csv`.

### F7 – Minor – XIAO reset / recovery not reachable after assembly
- The XIAO reset button (top, beside USB-C) ends up under the display (circle covers x ≤ 140.2 at y ≈ 121) and SWD/RST
  pads on the XIAO underside are covered from step 3. Recovery of a firmware that kills USB needs the double-tap
  reset → only possible from the side with a thin tool, before the case. Acceptable if firmware is tested before
  step 11 and 1200-baud auto-reset is used; mention it in README.

### F8 – Minor – exposed pin tails on the skin side next to electrodes
- XIAO pad 14 (+5V, 126.88, 118.92) annulus is ≈ 0.95 mm from E2 (RL) corner (126.25, 120.55); all 14 XIAO tails and
  the AD8232/display/SW1/J2/M1 tails are bare on the skin side. Sweat could bridge to E1/E2. README only asks for
  Kapton over U2/U3 top joints. Add "Kapton / nail-polish over all skin-side pin tails except E1/E2/U2 window".

### F9 – Minor – soldering access for the last step (display) is tight but possible
- Display pads y 143.95 are soldered on the skin side at the end. Neighbours: U3 body ends y 142.16 (x ≤ 116.55),
  J2 body (4 mm tall) ends y 141.35, board edge y 145.8. Pads are reachable from the board edge side only; worth a
  note "solder display from the bottom edge, iron at an angle".

### F10 – Info – RA spring on E3
- Spring point (104.75, 140.1) is clear of the AD8232 outline (y ≤ 135.05, ~5 mm) and of the display (circle edge at
  y ≈ 129 at that x; tab starts x 109.6). Fine in plan view; its length must reach the case above the display
  (≈ 15+ mm) – long and laterally unsupported; TODO 3 already open.

## Checked and OK (confirmed from files unless noted)
- Every schematic net ends on pads that exist on the real modules: XIAO pins 1–14 (D0 at USB end, D6/D7 at antenna end;
  mapping matches README), U2 VIN/SDA/SCL/GND×2, U3 VCC/GND/SDA/SCL/A0–A2 (A0–A2 to GND), U4 RA/LA/RL/GND/3V3/OUT/LO-/
  LO+, U5 1–7, J2 1–2, M1 1–2, SW1. Only U5.8 BLK (TFT_BLK to XIAO D3) ends on a pad with no pin on the 7-pin display:
  harmless stub, backlight always on, floating BLK is fine on 7-pin modules (depends on module: if an 8-pin variant is
  bought, check its order).
- Display pin order on PCB: pad 1 (113.48) RST=+3V3 … pad 7 (128.72) VCC, front view left→right, not mirrored.
- U2 MAX30102: placement on B is consistent (180° rotation only) with the v1.3 real-part description (VIN under the
  GND of the other row, two GND diagonal). U3 footprint identical to v1.3 (only stroke width changed); body direction
  correctness depends on the v1.3 claim (dry-fit recommended).
- Assembly order: U2/U3 top-side joints (in battery zone) are soldered before battery and AD8232; AD8232 header joints
  (bottom) are outside the U2 body (0.75 mm) and U3 body (0.75 mm), so step 4 before step 5 works; J2 and SW1 and M1
  joints are reachable at steps 6–7; the display is soldered last and is reachable (F9).
- Motor: M1 pads (142.4, 123.4/127.4) 4 mm from the motor edge, outside display and XIAO; 2 wires only.
- Pogo J2: 2 pins in body centre, top joints reachable before display; pad 1 square = VCHG; D4/D5 polarity correct.
- Battery wires: XIAO BAT pads only (no VBAT net on PCB). Under-XIAO top copper vias are tented (board default) and
  C1/C2 are 0805 (≤ 1.25 mm) – check that the BAT pad solder blobs do not land above C1/C2 (x 128.5–132.7, y 113.4–116.8)
  on the real XIAO.
- No extra signal wire is required by the design itself; the only wires remain battery and motor (subject to F4).

## Summary
No Critical. 3 Major (USB-C plug blocked by D4/D1/SW1 after step 7; battery-lead procedure forces a live LiPo or a
hidden splice and makes the battery non-replaceable; AD8232/display/XIAO-tail height stack not closed and likely
colliding at the stated 8.5 / 11–12 mm). 6 Minor (SDN no fallback pad – would need a wire if no pull-up; "úp"
orientation ambiguity; "1×9" header impossible; XIAO reset unreachable; bare skin-side tails; display soldering access).
