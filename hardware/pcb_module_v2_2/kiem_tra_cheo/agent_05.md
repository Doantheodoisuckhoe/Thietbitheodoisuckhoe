# Cross-check agent 05: pogo charger J2 in v2.2

Review only. No project file was changed apart from this report. Tools: KiCad 10 pcbnew Python dump of v2.1 and v2.2,
kicad-cli DRC (`--schematic-parity --severity-all`) on a scratch copy, bottom render, Excellon drill file.
Coordinates are KiCad absolute mm. The board origin is (100,100), and the outline runs x 100.0-143.7, y 100.0-145.8.

## J2 position: v2.1 vs v2.2 (confirmed from files)

| | v2.1 | v2.2 |
|---|---|---|
| Footprint | `Pogo_2pad_P2.54_TAM` (2 pads only, Fab 4.6 x 2.1) | `Pogo_TuTinh_2pin_P2.54` |
| Anchor (pad 1) | (132.50, 137.50), B.Cu, rot 0 | (127.00, 139.30), B.Cu, rot 0 |
| Pad 2 | (135.04, 137.50) | (129.54, 139.30) |
| Body (Fab) | - | x 122.02-134.52, y 137.30-141.30 |

- J2 moved by dx -5.5 mm and dy +1.8 mm. It stays on the bottom (skin) side with the same orientation, and the long axis runs along X.
- At the v2.1 position, the real 12.5 mm body would have spanned x 127.5-140.0 and covered the SW1 GND pins at x 137.9.
  That explains the move.
- The drill file `xuat/gerber/...-PTH.drl` has holes at X127.0/X129.54 Y-139.3 and none at the old position.
  It has 78 vias, which matches the README.
- The coordinates in the README table and layout text match the board: pads, body extents, "0.7 mm below E2"
  (137.30 - 136.60) and "1.85 mm above the display pin row" (143.15 pad edge - 141.30).

## Footprint check (confirmed from files)

- Fab body rect is x -4.98..7.52, y -2..2, which gives **12.5 x 4.0 mm**. Its centre x = 1.27 is the midpoint of the two pads, and the pads sit at y = 0.
  The pins are therefore centred in both axes. The mounting ears are not drawn, as intended.
- Courtyard = body + 0.25 mm. Silk outline = body outline (0.2 mm). Pad 1 is square and pad 2 is round, both 1.6 mm with 1.0 mm drill.
- On B.Cu the footprint is flipped top/bottom, so pad 2 stays at +2.54 in x. Seen from the skin side the order is mirrored, which is correct for a bottom part.
  The bottom render shows "SAC", both pads and "+" next to the square pad, all reading correctly.
- The height (~4 mm) is recorded only in the descr text and in `kich_thuoc.py`. There is no 3D model (see m7).

## Clearances (confirmed from files; DRC 0 violations / 0 unconnected / 0 parity, re-run by me)

| From J2 body (122.02-134.52 x 137.30-141.30) to | Gap |
|---|---|
| E2 copper (117.2-126.2 x 120.6-136.6) | 0.70 mm (y) |
| E1 copper | > 15 mm |
| E3 (top side, 100.75-108.75) | > 13 mm, opposite side |
| Motor 1027 circle (centre 133.6,129.5, r 5) | 2.8 mm |
| Motor keep-out rule area (y <= 134.8) | 2.5 mm |
| U3 module outline (x <= 116.55) | 5.5 mm |
| U5 display pin pads (top edge y 143.15) | 1.85 mm |
| SW1 pins (x 137.9) | 3.4 mm (SW1 is on the top side) |
| Bottom board edge (y 145.8) | 4.5 mm; left/right edges > 9 mm |

- No through-hole pin of another part lies under the body.
- J2 pad copper to the nearest foreign copper is >= 0.75 mm: TFT_SCK F.Cu at (125.2,138.2-138.8) and (126.6,137.6).

## Charge path (confirmed from files)

- **VCHG:** J2.1 (127.0,139.3) → B.Cu 0.5 mm via (127.6,137.8) → via 0.3/0.9 at (130.0,135.4) → F.Cu 0.5 mm → D5.2 (127.6,129.0)
  → F.Cu 0.5 mm → D4.1 TVS (131.6,127.0). D5.1 → +5V → XIAO pin 14 (5V).
  - All VCHG copper is 0.5 mm wide on 1 oz copper, which is good for well over 500 mA.
  - The single 0.3 mm via also carries more than 500 mA.
  - The via sits 0.6 mm outside the motor rule area and 1.9 mm outside the motor circle.
- **GND:** J2.2 (129.54,139.3) connects to three 0.5 mm F.Cu GND tracks plus thermal reliefs (0.5 mm spokes) to the GND pours on both layers. This is fine.
- Vias are tented on both sides (board setup `tenting front yes back yes`).

## Findings

### Major

**M1. The pogo contact face is on the skin side and is the tallest skin-side part.**
- *Basis:* geometry confirmed from files; the effect depends on the real part and case.
- J2 is on B.Cu with its solder pins on the PCB, so the magnetic contact face points at the skin, about 4 mm proud of the PCB.
  That is taller than the motor (2.7 mm) and U2/U3.
- Consequences:
  - (a) The case back plane is set by J2, so E1/E2 (flush) and the U2 optical window end up recessed by about 2-4 mm.
    The README already notes that the case needs bosses or springs.
  - (b) When worn, the J2 **GND contact touches the skin about 0.7 mm from the E2 RL electrode edge**.
    This adds a ground-referenced skin contact alongside the AD8232 right-leg drive, which holds the body at about Vref ≈ 1.65 V.
    It can shift common mode or load the RL output and add noise.
  - (c) The contacts are exposed to sweat.
- *Recommendation:* recess the pogo in the case back (contact face flush, or slightly below the skin-contact surface so it does not touch skin).
  Bench-test ECG quality with a finger on the J2 GND contact.

### Minor

**m1. The polarity marks are hidden after assembly, and reverse attach depends on the real part.**
- *Basis:* confirmed from files; the reverse-attach risk depends on the real part.
- The B.SilkS "+" (124.3-125.5, 138.7-139.9) and "SAC" (130.8-134.0, 138.4-140.2) are both inside the body outline, so they disappear under the pogo.
  There is no "-" on silk; it exists only on B.Fab.
  The marks are good for assembly (README step 6) but give no orientation cue to the user afterwards.
- If the real magnetic pair is not keyed by magnet N/S, the cable can attach rotated 180°.
  D5 SS14 then blocks the reverse current, but D4 SMAJ5.0A (unidirectional) conducts forward and carries the full charger current.
- *Check:* confirm that the magnets repel when reversed. TODO 5 in the README covers only the + pin, not keying.

**m2. README wording: "TVS SMAJ5.0A (D4) ở chân pogo" ("D4 at the pogo pin").**
- *Basis:* confirmed from files.
- D4 is at (131.6,127.0), about 13 mm of trace from J2.1, and the VCHG net reaches D5 before D4.
  In v2.1 the distance was about 10.6 mm, so the move made it slightly worse.
- ESD clamping still works but is less effective. Either fix the wording or move D4 nearer J2 in a later revision.

**m3. Single via on VCHG at (130.0,135.4).**
- *Basis:* confirmed from files.
- It is adequate for 100-500 mA. A second via is optional redundancy and not required.

**m4. Vias and tracks under the pogo body.**
- *Basis:* confirmed from files; the risk depends on the real part.
- Under the body:
  - Vias TFT_DC (130.8,138.0) and +3V3 (133.6,139.0) lie fully under the body.
  - Vias ECG_LOD (122.2,139.6) and TFT_BLK (132.8,141.4) straddle the outline.
  - B.Cu tracks: TFT_DC at y 141.0 (x 121.2-130.4), ECG_LOD at y 137.6, +3V3 and VCHG.
- All are tented and masked, so this is OK electrically. It matters only if the pogo base has exposed metal (magnet or shell).
- `kiem_tra_kich_thuoc.py` checks only through-hole pins under the body, not vias or tracks.

**m5. Hole and pad size for the pogo pins (1.0 mm drill, 1.6 mm pad).**
- *Basis:* depends on the real part.
- Measure the real pin diameter. With pins of 0.9 mm or more, the hole is too tight.

**m6. "J2" reference text crowding.**
- *Basis:* confirmed from files; cosmetic.
- The B.SilkS "J2" (127.16-129.28, 141.27-143.15) fills the 1.85 mm gap between the body outline (141.3) and the U5 pad row (143.15) edge to edge.
- DRC is clean, so this is cosmetic only.

**m7. No 3D model for J2.**
- *Basis:* confirmed from files; info.
- The 4 mm height is not visible in `pcb_mat_duoi_3d.png` or in any case-design export.

**m8. Motor magnet near the pogo magnets.**
- *Basis:* depends on the real part.
- The motor (which contains a magnet) is 2.8 mm from the pogo body magnets.
- Check that the charger snaps on squarely and that the motor still starts.

## OK / verified

- The footprint body is 12.5 x 4.0, the pins are centred and the pitch is 2.54. Courtyard and silk match the body.
- Pad 1 is square and on VCHG; pad 2 is GND. This matches the README and BOM.
- The position and side match the README, `gen_pcb.py` (27.0, 39.3, bottom) and the drill file. No stale holes or tracks remain at the v2.1 position.
- There is no overlap with E1/E2/E3, the motor circle or keep-out, U2/U3, SW1, the U5 pins or the board edge, and DRC is fully clean.
- VCHG/GND routing is continuous and 0.5 mm wide, which suits 100-500 mA. The vias are tented.
- The "+" sits on the correct side (bottom, next to the square pad) and reads correctly from the skin side.
- README, BOM and `bom_ngoai_mach.csv` all describe J2 consistently (12.5 x 4 x 4, + not yet verified).
