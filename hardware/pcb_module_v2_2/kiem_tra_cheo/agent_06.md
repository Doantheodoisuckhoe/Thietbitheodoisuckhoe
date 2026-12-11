# Cross-check agent 06: silkscreen and assembly documentation (PCB v2.2)

Scope: `dong_ho_module_v2_2.kicad_pcb`, `xuat/lap_rap.pdf`, `xuat/bom.csv`. Review only, no project file changed.
Method: pcbnew Python dump of all footprints, ref/value text, silk graphics and pads. Own geometric check of each
silk item's distance to every pad/mask opening on the same side (polygon-based). `kicad-cli pcb drc --schematic-parity
--severity-all` on a scratch copy. `kicad-cli pcb render` top/bottom. lap_rap.pdf text extracted with PyMuPDF/pdftotext and pages
rendered at 900 dpi. Scratch: `C:\Users\Admin\AppData\Local\Temp\claude\d17f97cdf0645e21\146effb1-a1ab-4727-ac0b-cc421e77fe87\scratchpad\kt\a06`.

## Findings

### F1 - Major - J2 "+ -" polarity label in the assembly drawing (B.Fab) is reversed (confirmed from files)
- In the J2 footprint, `fp_text user "+  -"` is on Fab at local (1.27, -1.3), with "+" over pad 1 and "-" over pad 2. That is correct only on the front.
- J2 is flipped to B.Cu. On the board the text is at (128.27, 140.60) on B.Fab, rotated 180 and mirrored. In the mirrored bottom view
  (lap_rap.pdf page 2), "+" sits under the pad 5.0 mm from the body's mirrored left end. That is **pad 2 = GND** (129.54, 139.30).
  "-" sits under **pad 1 = /VCHG** (127.00, 139.30). I measured this on the 900 dpi render of page 2. The body is 12.7 mm wide, and the pads
  are 5.04 mm and 7.6 mm from the mirrored edge.
- The B.Silkscreen "+" cross is correct. It is at (124.9, 139.3), next to pad 1, and pad 1 is the square pad. So the printed board is right,
  but the assembly drawing contradicts it on the charge-input polarity.
- The README says the "+" marker is next to pad 1, which is true for the silk only.
- Fix: replace the 2-character string with separate single-character texts placed at each pad, or delete the Fab "+ -".

### F2 - Minor - Assembly drawing hard to read (confirmed from files)
- The 43.7 x 45.8 mm board is plotted 1:1 on A4 landscape, so it fills only about 1/4 of the page. The Fab texts are 0.5-0.8 mm high.
- F.SilkS is drawn in light yellow on white, which gives very low contrast when printed.
- Fab texts overlap each other or other items:
  - C1's value "10uF" runs into C2. The extracted text reads "1C02uF".
  - D2 and D3 refs and values ("1N4148WS") overlap each other's bodies. The extracted text reads "D13N4148WRS 3".
  - "AD8232 (cao 8,5 mm)" overlaps the U4 ref, the "PCM" arrow and U3's drill row. "GC9A01 (tầng trên cùng)" crosses C1/C2.
  - The SW1 Fab ref overlaps the silk "SW1"/"SOS".
- Suggestion: plot with scale/fit-to-page and black-and-white mode, or plot each layer in a dark colour, and fix the Fab text positions.

### F3 - Minor - Some values are missing in the assembly drawing (confirmed from files)
- Q1's Value is hidden on F.Fab, so "AO3400A" does not appear anywhere in lap_rap.pdf. Q1 is the only placed SMD part without a value.
- Module values for U1-U5, J2, M1, SW1 and E1-E3 are hidden on Fab. That is acceptable, but U2/U3 (MAX30102 / CJMCU-30205) are not named on page 2.
- Refs and values that do appear match bom.csv: C1/C3 10uF, C2 100nF, D1/D5 SS14, D2/D3 1N4148WS, D4 SMAJ5.0A, R1 100R, R2/R3 100k.

### F4 - Minor - Display U5 has no pin labels on the silkscreen (confirmed from files)
- The RST/CS/DC/SDA/SCL/GND/VCC/BLK labels are on F.Fab only, at y = 142.35. The silk has only "U5" and the square pad 1.
- The silk is still sufficient for orientation, because pad 1 is square and the 8-pad row has a single position.
- U4 and U2, by contrast, have silk pin labels.
- Note (outside silk scope): bom.csv says U5 "Pad 8 BLK không dùng", but U5.8 is on net /TFT_BLK to U1.4. That is harmless, because the
  7-pin module has no pin there.

### F5 - Minor - U1 (XIAO) has no pin-1 / USB mark on the silkscreen (confirmed from files)
- U1 has no silk outline. "USB-C" and the outline are on F.Fab only.
- The orientation cue on the silk is the board text "ANTEN" at (134.5, 106.4) (the antenna end, opposite the USB), plus square pad 1 at
  (142.12, 118.92). Fab shows the USB at the y ≈ 120.7 end, and U1 is rotated 180, so pad 1 = D0 is next to the USB and pad 14 = 5V is
  opposite it. This is consistent with the XIAO pinout.
- The silk is adequate, but a 2x7 header fits rotated 180°, which would put 5V on D0. Adding "USB" or an arrow on the silk would be cheap insurance.

### F6 - Minor - Board-level silk 0.12-0.13 mm from THT pads (confirmed from files; below the usual JLC 0.15 mm)
- The F.SilkS line y = 104.5 (x 104.3-124.4) is 0.120 mm from U2 pad 1 (117.91, 105.52). U2 is THT, so it also has copper on F.
- The text "20.5 x 30 x 5.5 mm" at (114.1, 114.2) is 0.132 mm from the U2 pad 5-8 row (y = 115.68).
- KiCad DRC passes because `min_silk_clearance` = 0.0. The fab will just clip the silk. Nothing else is closer than 0.16 mm.
  The closest items are the stock footprint silks at 0.16 mm and the refs at 0.20 mm or more, e.g. E1 0.20, E3 0.21, D3 0.21, U2 0.22, U4 0.23.

### F7 - Minor - Ref placement could be misread (confirmed from files)
- "D3" (116.85, 140.41) sits 0.21 mm from U3's square pad 1 (115.00, 140.00). That pad is THT, visible on top, and is the visually nearest
  feature. D3 itself is 2.8 mm away, up and to the right.
- "R1" (141.91, 130.08) sits right against D1's silk bracket.
- "R2" is below-left of R2, between R2 and Q1.
- All refs are 2.3-3.9 mm from their own part centre, with no overlap. These are acceptable but could be tighter.

## Checked and OK
- **Reference count.** The PCB has 23 footprints and 23 visible references: C1-3, D1-5, E1-3, J2, M1, Q1, R1-3, SW1, U1-5. The schematic has
  the same 23 refs. bom.csv lists 20 of them, all except the electrodes E1-E3, which are bare copper with no part.
- **Side of each reference.** Every reference is on the silk layer of its own part's side. F parts use F.SilkS. B parts (E1, E2, J2, M1, U2, U3) use B.SilkS.
- **Bottom-side text.** All B.SilkS texts are mirrored and all F texts are not. DRC's mirrored/non-mirrored checks are clean.
- **Text size.** All refs are 1.0 mm high with 0.20 mm stroke. Pin labels and board notes are 0.8 mm high with 0.20 mm stroke. This meets the JLC
  minimum (0.8 mm / 0.15 mm) and the project rule (0.8 / 0.2).
- **DRC.** `--schematic-parity --severity-all` gives 0 violations. That includes silk_over_copper, silk_overlap, silk_edge_clearance, text_height
  and text_thickness, all set to "warning" and reported under severity-all. My own polygon check found no silk overlapping any pad/mask opening,
  and no silk outside the board edge.
- **Diode polarity on the silk.** In every case the closed end of the silk bracket is at pad 1 = cathode, and the 3D band agrees:
  - D1 (pad 1 +3V3, flyback cathode to the supply)
  - D5 (pad 1 +5V, blocking diode with cathode toward the 5V rail)
  - D4 (pad 1 /VCHG, TVS cathode to the rail)
  - D2/D3 (pad 1 /ECG_LOD, cathodes joined in the OR gate)
- **Q1.** The pin-1 triangle is at (137.66-138.34, 133.92-134.45), beside pad 1 (G, /MOTOR_G). Pad 2 is S/GND and pad 3 is D/MOTOR_N, which
  matches the standard SOT-23 G-S-D pinout of the AO3400A.
- **U2 B.SilkS pin labels.** Each label sits at its own pad x position and matches the nets: VIN=+3V3, SDA, SCL, GND / GND, RD, IRD, INT.
- **U4 F.SilkS pin labels.** RL/LA/RA over pads 3/2/1 and GND/3V3/OUTPUT/LO-/LO+/SDN beside pads 4-9 match the nets.
  The U4 square pad is pad 4 (GND), not pad 1, as in the library footprint. That does no harm, because the labels identify every pin.
- **Motor M1.** The B.SilkS "+" at (140.6, 123.4) is beside pad 1 = +3V3. The Fab "+"/"-" on page 2 are also correct, because they are single characters.
- **Electrode labels.** "LA" (E1), "RL" (E2), "RA" (E3), "MAT DA", "SAC", "MOTOR" and "SOS" are placed sensibly. The board version text "v2.2 11/2026"
  is on F.SilkS, and the lap_rap.pdf title block says Rev 2.2 / 2026-11-17.
- **Assembly drawing pages.** Page 1 is top (F.Fab + F.SilkS). Page 2 is bottom, mirrored correctly.
  The U3 Fab labels A2..VCC run top to bottom, which matches pad 8..pad 1 (VCC = pad 1 at y = 140).

## Depends on the real part
- The pogo's real polarity and the charging cable mating are covered by the silk "+" only. F1 must be fixed so the drawing does not mislead.
- SW1 and M1 are "TAM" (provisional) footprints. Their silk and labels assume the current pad spacing.
