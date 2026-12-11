# Cross-check agent 03 - module footprints vs real modules (v2.2)

Review only. No project file changed except this report. Scratch: `...\scratchpad\kt\a03` (dump.py, chir.py, v13/v21/v22 pad dumps).
Method: pcbnew (KiCad 10) dump of every placed module pad (position, size, drill, net, side, rotation) for v1.3
(`hardware/pcb_module`, sent to fab 01/11/2026), v2.1 (`hardware/pcb_module_v2`) and v2.2; pad-by-pad diff of the
`.kicad_mod` files; chirality test (sign of cross product pin1->pin2 x pin1->reference) on the placed boards;
`cong_cu/kiem_tra_kich_thuoc.py` re-run (run with `-B`, nothing written): "2598 conditions, 0 errors" (self-consistency only).

## Result: no Critical or Major footprint error found

| Module | Pads (local) | Placed | Verdict |
|---|---|---|---|
| U1 XIAO | 2x7, pitch 2.54, rows 15.24; pad 1 rect (0,0), 1..7 down left column, 8..14 up right column, USB-C at -y | F.Cu, rot 180, pad 1 at (142.12,118.92) | Pads identical to v1.3 and v2.1, same chirality (-38.71 in all three). Nets: 1 D0=ECG_OUT, 2 D1=ECG_LOD, 3 D2=MOTOR_EN, 4 D3=TFT_BLK, 5 D4=SDA, 6 D5=SCL, 7 D6=TFT_DC, 8 D7=TFT_CS, 9 D8=SCK, 10 D9=SOS, 11 D10=MOSI, 12 3V3, 13 GND, 14 5V = correct XIAO pinout (D0 next to USB on the left seen from the component side; 5V top-right). OK |
| U2 MAX30102 2x4 | rows y=+-5.08 (10.16), pitch 2.54; 1 VIN 2 SDA 3 SCL 4 GND / 5 GND 6 RD 7 IRD 8 INT, pad 5 in the same column as pad 1 | B.Cu flipped, rot 0 | Pads identical to v1.3; placed relative pad positions identical to v1.3 and v2.1 (chirality -25.81 in all). Seen from the top through the board (= the label side, which faces the board) and turned 180 deg: rows "GND RD IRD INT" / "VIN SDA SCL GND" with GND above VIN, diagonal GNDs = exactly the label-side description measured in v1.3 README item 2. Not mirrored. OK |
| U3 CJMCU-30205 1x8 | 1 VCC 2 GND 3 SDA 4 SCL 5 OS 6 A0 7 A1 8 A2, pitch 2.54, body on +y | B.Cu flipped, rot 90 | Pads identical to v1.3; v1.3 was flipped rot 0, v2.2 flipped rot 90: rotation only, chirality unchanged (-15.24 both; body/chip circle at (109.0,131.11), i.e. on -x side of the pin row). Nets VCC=3V3, GND, SDA, SCL, OS open, A0-A2=GND (0x48). OK |
| U4 AD8232 9 holes | 1 RA (19.05,0), 2 LA (16.51,0), 3 RL (13.97,0); 4 GND..9 SDN at x=0, y=10.033+n*2.54 | F.Cu, rot 0, origin (101.9,101.5) | Exactly equal to `cong_cu/kich_thuoc.py` AD8232_PADS and to v2.1. Top side, component side up, so no mirroring. Order GND 3V3 OUTPUT LO- LO+ SDN (top->bottom) and RL LA RA (left->right) matches v1.3 README item 5. Nets: RA/LA/RL to E3/E1/E2, GND, 3V3, OUTPUT->D0, LO-/LO+ -> D3/D2 diodes, SDN open. OK |
| U5 GC9A01 7 pin | pads 1..8 at x=(i-4)*2.54, y=+24.7 from circle centre: RST CS DC SDA SCL GND VCC (BLK) | F.Cu, rot 0, centre (121.1,119.25), row y=143.95 | Equal to kich_thuoc.py and v2.1. Display on top, screen facing out = top view, pad 1 (rect) on the left: matches "front view left->right RST CS DC SDA SCL GND VCC". Nets: RST=3V3 (firmware uses rst=-1, confirmed in `firmware/ble_suc_khoe/ble_suc_khoe.ino:145`), CS=D7, DC=D6, SDA=MOSI D10, SCL=SCK D8, GND, VCC=3V3. OK |

Holes/pads, all module pads: drill 1.0 mm, pad 1.6 mm (annular ring 0.30 mm), pitch 2.54, through all copper + both masks.
Right for 0.64 mm square header pins (diagonal 0.91 mm). Pad-to-pad gap 0.94 mm. Pad 1 is square on every module (U4 marks pad 4 GND square instead). OK.

"24.7 mm" claim: distance from the **centre of the round display** to the **centre line of the pin row** (not a mounting hole
and not a board dimension). Internally consistent: 19.05 (radius of 38.1) + 24.7 + 1.65 (pin centre to tab tip) = 45.4 = GC9A01_DAI.
Pin row is 1.9 mm from the bottom board edge (pad copper 1.1 mm from edge); the circle (y 100.2..138.3) and tab stay inside the board.

## Findings

1. **Minor - AD8232 coordinates look derived, not caliper-measured** (depends on real part). Every value is an exact inch multiple:
   10.033 = 0.395", 13.97/16.51/19.05 = 0.55/0.65/0.75", screw holes 24.257 x 32.004 = 0.955 x 1.26", and the RA/LA/RL row sits
   exactly on the screw-hole line y=0. That is typical of the SparkFun design data. Red clones are usually exact copies, but the
   README says "measured on the real module". Before ordering, print `xuat/lap_rap.pdf` page 1 at 1:1 and lay the real module on it
   (or poke its pins through the paper); the 3-hole row to 6-hole column offset (13.97 / 10.033 mm) is the critical value.
2. **Minor - MAX30102 row spacing 10.16 mm vs 10 mm measured** (v1.3 README item 2, "đo 27/10/2026 ... hai hàng cách 10 mm").
   Footprint (same as v1.3) uses 10.16. 0.08 mm per row fits inside the hole clearance (1.0 drill - 0.64 pin = 0.18 mm per side),
   and 10.16 is most likely the true value rounded down by the caliper reading. No change needed; worth a recheck.
3. **Minor - GC9A01 order and 24.7 mm rely only on the statement "confirmed on the real module"** (v2.1 README still had
   "⚠ THỨ TỰ CẦN KIỂM TRA TRÊN MODULE THẬT"). Nothing in the repo records the measurement (photo or note). Footprint, schematic
   and firmware are consistent with RST CS DC SDA SCL GND VCC left->right seen from the screen face. If the module's silkscreen is
   on the back, it reads VCC GND SCL SDA DC CS RST left->right from the back - that is the same thing; just do not use the back-view
   order when checking.
4. **Minor - pad 8 (BLK) / D3 has no effect with the 7-pin display.** U5 pad 8 is on net /TFT_BLK (XIAO D3) but the 7-pin module
   has no BLK pin, so the firmware's backlight control (`ble_suc_khoe.ino:772,795,855`, sleep mode) does nothing: backlight is
   always on. Not a footprint error; affects battery life expectations only.
5. **Minor - CJMCU-30205 pin order/side not independently verifiable from files** (depends on real part). v2.2 is the same chirality
   as v1.3 (chip side away from board, i.e. towards skin). v1.3 README says the order was matched to a photo, but whether v1.3 was
   tested assembled is not recorded in the repo (v1.3 was "sent to fab 01/11/2026"). If a v1.3 board was assembled and I2C 0x48
   answered, this item is closed.
6. **Minor - XIAO BAT+/BAT- wires and USB-C** (depends on real part / mechanics). BAT pads are on the XIAO underside, facing this
   board across the ~2.5 mm header gap. C1/C2 (0805, +3V3/GND terminals, ~1.25 mm high) sit under the XIAO body at y 114.1-116.1
   (3-5 mm in from the USB end). Make sure the wire joints at BAT+/BAT- cannot touch C1/C2 terminals (Kapton on the caps or route the
   wires away). USB-C points into the board (rot 180, towards y~123); D4/D5 SMA diodes (2.3 mm high) at y 125-129 are close to where a
   USB-C plug overmold would sit - check the plug fits for programming before the display is soldered.

No mismatch found in: pin order vs net names for all five modules, pitch, row spacing, drill/pad size, top/bottom side, and
mirroring of the bottom-side U2/U3 (both unchanged in chirality from v1.3).
