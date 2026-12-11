# Cross-check agent 07: manufacturing files (rev 2.2)

Date: 2026-11-17. Scope: `xuat/gerber_dong_ho_module_v2_2.zip`, `xuat/gerber/*`, `dong_ho_module_v2_2.kicad_pcb` / `.kicad_pro`, README fab section.
Method: zip unpacked to scratch; gerbers and drill files exported again with kicad-cli 10.0.7 from a **scratch copy** of the board; DRC run on the copy (with and without refilling zones); pcbnew Python geometry checks. No project file was changed except this report.

## Result: no Critical or Major findings. The fab package is ready for JLCPCB 2-layer standard, provided ENIG is chosen on the order form.

## Findings

| # | Severity | Finding | Evidence | Type |
|---|---|---|---|---|
| 1 | Minor | The surface finish is not in the fab data. The gbrjob has `"Finish": "None"`. "Be mat ENIG" is only in title-block comment 1, which is not plotted (`plotframeref no`). | `dong_ho_module_v2_2-job.gbrjob` GeneralSpecs. The README (section "Dat mach o xuong") correctly says to choose ENIG in the order. | Depends on fab choice. JLC ignores gbrjob, so ENIG must be selected by hand on the order. The default HASL would put Sn/Pb (or lead-free solder) on skin-contact pads. |
| 2 | Minor | The mask openings on the ECG pads are exactly the copper size (0 expansion; `pad_to_mask_clearance 0`, no local margin). With JLC mask registration of about ±0.05 mm, the mask may lap slightly onto the pad edge. This does not matter for electrode function. A 0.05 mm expansion would give a cleaner edge. | F_Mask D18 RoundRect 8.0 x 9.6 r1.2 at (104.75, 140.10) = copper E3. B_Mask D12 RoundRect 9.0 x 16.0 r1.35 at (121.70, 128.60) E2 and (134.50, 113.40) E1 = copper. | Confirmed from files |
| 3 | Minor | Two silkscreen texts are 0.8 mm tall with 0.2 mm stroke: "v2.2 11/2026" and "cat chan + Kapton". JLC recommends at least 1.0 mm height (0.15 mm stroke) for legibility. 0.8 mm prints, but may look blurred. Everything else is at least 1.0 mm tall. | pcbnew text scan, F.Silkscreen | Confirmed from files; cosmetic |
| 4 | Info | The NPTH drill file contains only a header (no tools or hits). This is expected because the board has no NPTH holes, the README says so, and JLC accepts it. You could also leave the file out of the zip. | `-NPTH.drl` | Confirmed |
| 5 | Info | The gerbers contain no fab-notes or drawing layer. The revision appears in X2 `%TF.ProjectId,...,2.2*%` on every layer, in the gbrjob `"Revision": "2.2"`, and in the silkscreen text "v2.2 11/2026". The title block says "Dong ho suc khoe - module", rev 2.2, 2026-11-17. Thickness, copper weight and finish are only in the README and the order form. | gerber headers, gbrjob, title block | Confirmed; the order form must match the README |
| 6 | Info | The board is 1.6 mm thick (gbrjob `BoardThickness 1.6`, matching the README). A thinner 1.0 or 1.2 mm board would make the watch thinner. Through-hole parts and header pins work with either. | gbrjob, design settings | Depends on fab and design choice |

## Verified OK

- **Zip contents.** The zip holds 14 files: F/B Cu, F/B Mask, F/B Paste, F/B Silkscreen, Edge_Cuts (.gm1), PTH.drl, NPTH.drl, PTH and NPTH drill maps (gerber X2), and the job file. All 14 are **byte-identical** to `xuat/gerber/*` (cmp).
- **Match with the current board.** I exported again from the current `.kicad_pcb` (scratch copy) using the README commands (`-l F.Cu,...,Edge.Cuts`, and drill with `--excellon-separate-th --generate-map --map-format gerberx2`). All 14 files match apart from the CreationDate and date comment lines (0 other differing lines). `--board-plot-params` output (.gbr names) also matches line for line apart from timestamps.
- **Zone fills are current.** After refilling the zones with ZONE_FILLER on a copy, the F_Cu and B_Cu gerbers come out identical to the shipped ones. DRC with `--refill-zones` reports 0 violations, 0 unconnected items and 0 footprint errors. DRC with `--schematic-parity` reports 0 parity issues. Ignored checks are only: missing courtyard, track not centred on via, tuning profile, footprint filter mismatch, footprint type mismatch.
- **Board outline.** The outline is closed: 4 lines and 4 arcs of R 2.0 mm, 0.1 mm stroke, a single contour with no holes, and no Edge.Cuts inside footprints. It measures **43.7 x 45.8 mm** (x 100.0 to 143.7, y 100.0 to 145.8), with an area of 1998 mm² after the rounded corners. This matches the README (43.7 x 45.8). The gbrjob "Size 43.8 x 45.9" includes the line width.
- **Drills.** The PTH file has 133 hits in two tools: T1 0.30 mm (78 vias, matching the README count of 78) and T2 1.00 mm (55 component holes). The files are metric, decimal and absolute. There are no NPTH holes.
- **Tracks.** Widths are 0.30 mm (388 segments) and 0.50 mm (143 segments). The minimum is 0.30 mm, well above JLC's 0.127 mm (0.1 mm).
- **Clearance.** Rules are 0.25 mm clearance and 0.65 mm for zones, and DRC is clean. JLC requires at least 0.127 mm (0.1 mm).
- **Vias.** All 78 vias are 0.9 mm pad with 0.3 mm drill, giving a 0.3 mm annular ring. JLC requires a hole of at least 0.3 mm (0.2 mm with extra cost) and a pad of at least 0.45 to 0.5 mm. Vias are tented on both sides (`tenting front/back yes`).
- **PTH pads.** The minimum annular ring is 0.30 mm (1.6 mm pad on a 1.0 mm hole, for example SW1.1). JLC requires at least 0.13 to 0.15 mm.
- **Hole spacing.** The smallest hole-to-hole edge gap is 1.02 mm (a via on /TFT_DC next to U1.5). The smallest hole-to-board-edge gap is 0.80 mm (M1.1, M1.2 and SW1 pins at x = 142.4).
- **Copper to edge.** Polygon test on both layers: no copper (tracks, pads, filled zones) lies within 0.35 mm of the outline. At 0.40 mm only 0.0007 mm² shows up, which is arc approximation, so the true gap is 0.4 mm, matching the rule `min_copper_edge_clearance 0.4`. JLC requires at least 0.3 mm (0.2 mm minimum).
- **ECG pads E1, E2, E3.**
  - E1 (/ECG_LA) and E2 (/ECG_RL) are 9 x 16 mm on B.Cu + B.Mask, on the skin side ("MAT DA").
  - E3 (/ECG_RA) is 8 x 9.6 mm on F.Cu + F.Mask.
  - None of them has paste, and no paste aperture appears at these coordinates in the paste gerbers.
  - Mask openings are present in the gerbers on the correct sides.
  - There are no vias within 0.5 mm of any electrode, and no silkscreen overlaps any mask opening (0 mm² on both sides).
- **Paste.** Paste is only on SMD pads. No PTH pad has paste. Every SMD pad except the electrodes has paste. B_Paste is empty because there are no back-side SMD parts.
- **Silkscreen.** Line width is 0.2 mm, text is at least 0.8 mm tall, and no silkscreen lies over exposed copper.
- **Stackup.** The gbrjob specifies 2 layers, 1.6 mm, 35 µm copper (1 oz) and FR4, matching the README.
