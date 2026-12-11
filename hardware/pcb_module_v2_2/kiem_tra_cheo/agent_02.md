# Cross-check agent 02 — DRC and copper connectivity (rev 2.2)

Date: 2026-11-17. Review only; no project file changed except this report.
Scratch: `C:\Users\Admin\AppData\Local\Temp\claude\d17f97cdf0645e21\146effb1-a1ab-4727-ac0b-cc421e77fe87\scratchpad\kt\a02`

## 1. Official DRC (re-run on a copy)

`kicad-cli pcb drc --schematic-parity --refill-zones --severity-all --format json` (KiCad 10):

- Violations: **0** - Unconnected items: **0** - Schematic parity issues: **0**
- Without `--refill-zones` (fill stored in file): also 0 / 0, so the saved fill is not stale.
- ERC (`kicad-cli sch erc --severity-all`): 0 violations.
- `drc_exclusions` in .kicad_pro: **empty** (nothing hidden by exclusions). No custom `.kicad_dru`.

### Ignored / downgraded rules
Ignored in .kicad_pro: `footprint_filters_mismatch`, `footprint_type_mismatch`, `missing_courtyard`,
`track_not_centered_on_via`, `tuning_profile_track_geometries`. Several others are warnings (track_dangling,
via_dangling, isolated_copper, net_conflict, silk_*, hole_to_hole ...), same set as v2.1.

To check whether they hide anything, I re-ran DRC on a copy with **every** rule forced to `error`. Result:
0 violations, 0 unconnected, and only 5 parity items, all `footprint_filters_mismatch`
(E1, E2, E3, J2, M1 use custom DoAnModule footprints that do not match the generic symbol filters
`Connector*:*_1x??_*` / `PinHeader*`). These are cosmetic. **The ignored rules hide no real problem**
(no missing courtyards, no type mismatches, no off-centre tracks on vias, no dangling, no isolated copper).

## 2. Design rule values

| Rule | Value |
|---|---|
| Copper layers | 2 |
| Min track width | 0.20 mm (used: 0.30 signal, 0.50 for +3V3, +5V, GND, VCHG, MOTOR_N) |
| Min clearance | 0.25 mm (netclasses Default and Nguon both 0.25) |
| Via | 0.9 / 0.3 mm drill (all 78 vias), min annular 0.3 mm |
| Min through drill | 0.3 mm; hole clearance 0.25; hole-to-hole 0.5 |
| Copper to edge | 0.4 mm |
| Board bbox | 43.8 x 45.9 mm |

Measured independently: the closest different-net copper pairs are about 0.30-0.35 mm apart
(e.g. +5V U1.14 vs /ECG_LA track at ~125,119 F.Cu; I2C_SDA vs I2C_SCL at ~125.7,121.3 F.Cu;
MOTOR_N M1.2 vs MOTOR_EN track at 141,127.8 B.Cu). All above the 0.25 rule and well above typical fab limits.

## 3. Independent connectivity check (pcbnew Python, zones refilled)

Two methods:
1. pcbnew connectivity (`GetConnectedItems`, union-find per net, keyed by UUID).
2. Own geometry: every pad (per flashed copper layer), track, via and **each filled-zone outline separately**
   as a node; same-layer shape collision joins nodes; vias/THT pads join layers. Different-net collisions reported as shorts.

Results (both methods agree):
- **Every net is one connected island** containing all its pads: +3V3 (11 pads), GND (19 pads), +5V, VCHG,
  ECG_LA/RA/RL, ECG_OUT, ECG_LOD (4 pads), LO_P, LO_N, I2C_SDA/SCL (3 pads each), TFT_CS/DC/MOSI/SCK/BLK,
  MOTOR_EN, MOTOR_G, MOTOR_N, SOS_BTN.
- GND zones: F.Cu 20 filled outlines, B.Cu 13 outlines; island removal = "always". In the geometric check
  **all 33 outlines belong to the single GND island** — no floating copper.
- Different-net copper contacts (shorts): **0**.
- Dangling track ends: **0**. Vias connected on only one layer: **0**.
- Pads with no net: **0**. Single-pad "unconnected-(...)" nets (U2 INT/IRD/RD, U3 OS, U4 SDN) are intentional no-connects.
- 3 rule areas (no net): "Pin LiPo 502030" (F.Cu, no footprints), "Anten XIAO" (both layers, no tracks/vias/pour),
  "Motor 1027" (B.Cu, no tracks/vias). DRC reports no intrusions.

**Conclusion: no bodge wire is needed to complete any net.** Only battery (to XIAO BAT pads, off-board) and
motor wires remain, as intended.

## 4. Findings

| # | Severity | Finding | Evidence | Basis |
|---|---|---|---|---|
| 1 | Minor | `/TFT_BLK` is fully routed from U1.4 (D3) to U5 pad 8, but README says the real display is a 7-pin module and pad 8 is unused. The trace ends on a pad with no pin; harmless, but D3 should be left as input/unused in firmware. | U1.4 -> U5.8, 23 track segments + via at 132.8,141.4 | Confirmed from files; real part has no BLK pin per README |
| 2 | Minor | Five ignored `footprint_filters_mismatch` items (E1, E2, E3, J2, M1). Cosmetic; acceptable to keep ignored. | strict DRC run | Confirmed from files |
| 3 | Info | U5 pad 1 (RST) and pad 7 (VCC) both tied to +3V3; correct only if the real module order is RST CS DC SDA SCL GND VCC as stated in README. | U5 pads 1..7 | Depends on real part (README says verified) |
| 4 | Info | Rule severities identical to v2.1 (no new suppressions added in 2.2). | .kicad_pro comparison | Confirmed from files |

No Critical or Major findings in my scope.

## 5. What was OK
- DRC 0/0/0 with refill and without; parity 0; ERC 0; no exclusions.
- Forcing all ignored/warning rules to error reveals nothing beyond cosmetic footprint-filter mismatches.
- All nets single-island; all zone islands attached; no shorts, no dangling tracks/vias.
- Rules conservative (0.25 clearance, 0.3/0.5 tracks, 0.9/0.3 vias, 0.4 edge); actual minimum gap ~0.3 mm.
- Electrode pads E1/E2 on B.Cu with B.Mask opening, E3 on F.Cu with F.Mask (exposed copper as intended).
