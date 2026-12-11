# Agent 09: independent cross-check of the power and signal-integrity design (board rev 2.2)

Scope: `dong_ho_module_v2_2.kicad_pcb` / `.kicad_sch` (rev 2.2, 17/11/2026), the BOM, the README, and `docs/AD8232.pdf`.
Method: I loaded the board with KiCad 10 pcbnew Python. Scripts walked the copper graph to get trace path lengths, measured
how far ECG traces run parallel to aggressor nets, listed the copper around each electrode, sampled the GND fill near the
antenna, and broke the GND fill into fragments. Scratch scripts are in the session scratchpad (`kt/a09`), not in the project.
I did not modify any project file.
All coordinates are KiCad absolute mm. The board outline runs from (99.95, 99.95) to (143.75, 145.85). Top = F.Cu.
Bottom (B.Cu) = the skin side.

Legend: **[F]** = confirmed from the files. **[R]** = depends on the real part or build, or needs a measurement.

---

## Findings

### 1. MAJOR: The GND pogo contact J2.2 faces the skin and pulls the body to circuit GND, below the AD8232 input range [F + R]
- J2 is on B.Cu, the skin face. The pogo body spans x 122.0–134.5, y 137.3–141.3. Pad 2 is GND at (129.54, 139.3) and
  pad 1 is VCHG at (127.0, 139.3). The pogo body is 0.7 mm from the RL electrode E2 (y 136.6), and the pads are 2.0 mm from E2.
- The pogo contacts have to face outward for the magnetic charger to attach, so the GND contact will touch the wrist.
  Through the skin it ties the body to 0 V. The AD8232 RLD output holds the body near mid-supply through a high-value
  series resistor on the module, so the skin GND contact wins this fight.
- AD8232 datasheet (docs/AD8232.pdf): the input voltage range is **0.2 V to +VS**, and CMRR is only specified for
  VCM = 0.35–2.85 V. A body held at about 0 V puts RA and LA outside that range. Expected symptoms: saturation, false LO±
  (leads-off) detection, or loss of mains rejection.
- Fix: make sure the GND pogo face cannot touch skin (recess it, put it on the case side, or cover it in a rubber well).
  The alternative is to switch the GND contact (for example, only connect it when VCHG is present). Test: run ECG with
  the pogo face touching skin, then insulated.

### 2. MAJOR: Exposed solder joints on the skin side sit close to the ECG electrodes (leakage/DC injection) [F geometry, R enclosure]
- The skin side carries the flush-cut solder joints of all through-hole parts: XIAO ×14, AD8232 ×9, display ×8, U2 ×8,
  U3 ×8, J2, M1, SW1. Assembly step 3 only says "cut flush on the skin side" and calls for no insulation there. Kapton is
  specified only on the top side.
- Edge-to-edge distances from E1 (LA, B.Cu, x 130–139, y 105.4–121.4):
  - **2.32 mm** to every XIAO pin pad: +3V3 (pin 12), +5V (14), GND (13), SPI/I2C pins, ECG_OUT, MOTOR_EN.
- Edge-to-edge distances from E2 (RL, x 117.2–126.2, y 120.6–136.6):
  - **1.01 mm** to XIAO pin 14 (+5V) pad.
  - **1.40 mm** to U3 pads 3–8 (I2C SDA/SCL, OS, GND).
  - 2.0 mm to the J2 VCHG pad.
- Sweat can bridge a gap of 1–2.3 mm. A path from a 3.3 V or digital joint into the high-impedance LA input exceeds the
  ±300 mV DC differential input range, so the AD8232 saturates. It also injects digital noise.
- Tented vias and masked tracks sit as close as 0.35 mm to E1 and E2: SOS_BTN, ECG_LOD, TFT_SCK, TFT_DC, ECG_OUT. Mask
  covers them (tenting front/back = yes), so this only becomes a risk if the mask is abraded. Noted as Minor.
- Fix: coat or Kapton the whole skin side except the E1/E2 windows, or make sure the case back covers everything but the
  electrodes. Keep at least 3 mm between electrodes and any exposed copper in future layouts.

### 3. MAJOR: Electrode input traces run alongside the I2C and SPI clocks for long distances [F]
These are my measurements: edge gap on the same layer, parallel length within 1 mm.
- **ECG_LA** (27.9 mm, 3 vias): runs parallel to **I2C_SCL for about 19.2 mm at a 0.33 mm gap** on F.Cu
  (x 122–129, y 104–120, under the XIAO). It also passes 0.33 mm from the XIAO +5V pin and 0.4 mm from a TFT_CS via.
- **ECG_RL** (22.9 mm): runs parallel to **TFT_SCK for about 23.8 mm at a 0.41 mm gap** (F.Cu, x 120–123, y 103–120).
  It also crosses +3V3, SDA, SCL, CS and MOSI on the other layer.
- **ECG_RA** (45.3 mm, the longest electrode trace; 32.7 mm of it on the skin-side B.Cu):
  - 8.6 mm parallel to TFT_MOSI at 0.69 mm, plus 2 crossings.
  - 10.7 mm parallel to +3V3 at 0.6 mm.
  - On F.Cu, a TFT_MOSI track is 0.38 mm from the E3 pad.
- These are high-impedance nodes (electrode/skin, MΩ). I2C FIFO polling of the MAX30102 (tens of Hz) and display frame
  bursts can be rectified in the input stage and appear in the 0.5–40 Hz ECG band. **[R]** The size of the effect depends
  on the RC input network on the CJMCU-8232 module.
- Fix: reroute LA and RL away from SCL and SCK (≥ 1 mm, or a GND guard). As an interim measure, the firmware should not
  update the display or poll I2C while ECG is being captured.
- ECG_OUT (51.4 mm, 4 vias) runs 18.4 mm parallel to I2C_SDA at 0.33 mm and 25 mm next to ECG_LOD. It is a low-impedance
  op-amp output, so this part is only Minor.

### 4. MAJOR: The motor runs from the XIAO 3V3 LDO; budget and battery life [F topology, R currents]
- M1.1 is on +3V3. No VBAT net exists on the board: the battery is wired directly to the XIAO BAT± pads. So the motor
  (about 60–90 mA running, more at start), the display backlight (about 20–40 mA, **always on** because BLK is not
  connected on the 7-pin module), the MAX30102 LED pulses (up to 50 mA), the nRF52840 radio (5–15 mA), and the
  IMU/mic/AD8232/MAX30205 (about 3 mA) all share the XIAO on-board 3V3 regulator.
- Estimated peak is about 200–270 mA. That is fine if the XIAO LDO is a ~600 mA part (RT9080-class), and marginal or too
  much for a ~200 mA LDO. **[R]** Check the actual regulator on the Seeed schematic. Also measure 3V3 sag when the motor
  starts at VBAT ≈ 3.5 V, where LDO dropout matters.
- Battery life: the backlight can never be switched off. About 30–40 mA continuous from a 502030 (~250 mAh) gives only
  about 6–8 h. While charging at 50/100 mA (BQ25101), the always-on load eats most of the charge current. Charging becomes
  slow, and termination may never occur unless the XIAO supplies the system from VBUS. **[R]**
- Fix: add a P-MOSFET high-side switch on the display VCC (or use a module that has a BL pin). Consider feeding the motor
  from VBAT through a pad.

### 5. MINOR: The 3V3 trunk is a 107 mm daisy chain, and motor current flows past the AD8232 supply tap [F]
- Path lengths from XIAO pin 12 (+3V3), along copper:

  | Pad | Path length |
  |---|---|
  | C1 | 2.9 mm |
  | C2 | 4.6 mm |
  | U2 | 14.4 mm |
  | **U4 AD8232 pin 5** | 32.4 mm |
  | U3 | 56.8 mm |
  | U5.1 | 63.6 mm |
  | U5.7 | 73.2 mm |
  | C3 | 87.0 mm |
  | D1 | 97.2 mm |
  | **M1** | 106.7 mm |

  The path uses 0.5 mm traces and 7 vias.
- The route is: XIAO, then U2, then the AD8232 tap at the via (107.4, 114.0), then down the left side and along the
  bottom, then up the right side to the motor. So motor current, including brush noise, flows through the trunk upstream
  of the AD8232 tap. The DC drop is about 3–5 mV at 100–150 mA, which is harmless for power. However, AD8232 REFOUT
  follows VS/2, so some motor noise reaches ECG_OUT.
- No branch runs directly from C1/C2 to the motor. C3 (10 µF) sits near the motor, which is good, but it is about 14 mm
  from display VCC.
- Fix (optional): run a separate 3V3 branch from C1/C2 to the motor, or add a ferrite bead plus 1–10 µF at AD8232 pin 5.

### 6. MINOR: GND pours are heavily fragmented; motor and charge returns take a long serpentine path [F]
- The F.Cu GND fill is 421.8 mm² in **20 pieces**. The B.Cu fill is 388.9 mm² in **13 pieces**. Nine pieces are slivers
  under 2 mm² around through-hole pads. There are 16 GND vias, and 9 of them are clustered in the AD8232 header corner.
- The Q1 source, C3, the D4 TVS anode and R2 sit on an F.Cu island (24.5 mm², x 134–138, y 123–137) that has **no
  stitching via**. Its route to XIAO GND (U1.13) is:
  1. a track to the SW1 GND pad
  2. F/B fill to the J2.2 pad
  3. a track to the large F.Cu island under the battery
  4. the U2.5 pad
  5. an 11 mm B.Cu track to U1.13

  The total is about 55 mm.
- The AD8232 GND (U4.4) also reaches U1.13 through U2.4/U2.5, so it shares the U2.5→U1.13 segment with the motor and
  charge returns. The offset is about 1–2 mV, which is negligible against an ECG_OUT swing of about 1 V. The larger
  concerns are loose return paths for the SPI edges and EMI.
- Around the XIAO GND pin itself, the F.Cu fill is only three slivers of about 0.9 mm².
- Fix: add stitching vias, especially in the Q1/C3/D4 island and next to U1.13, and route a direct GND track from Q1/C3 to U1.13.

### 7. MINOR: The charge-path TVS sits far from the connector [F]
- J2.1 (VCHG) to D4 SMAJ5.0A is 13.3 mm of trace with 1 via. J2.1 to D5 SS14 is 10.5 mm. The D4 GND return reaches J2.2
  only through the fragmented-GND path above (> 20 mm loop). That inductance weakens ESD clamping.
- Fix: place D4 right next to J2, with a short GND path to J2.2.
- Polarity is correct [F]. D5 has its cathode (pad 1) on +5V and its anode on VCHG, so it blocks back-feed into the pogo.
  D4 has its cathode on VCHG and its anode on GND.
- Expected drop is about 0.3–0.4 V for an SS14 at ≤100 mA, so the XIAO 5V pin sees about 4.6 V. That is OK for the
  BQ25101 [R].
- On reverse polarity, D5 blocks but D4 is forward-biased and conducts the full charger current. **[R]** Confirm that the
  magnetic connector cannot mate reversed.
- Note: SMAJ5.0A has VRWM = 5.0 V. A 5.25 V USB supply slightly exceeds VRWM, so leakage rises but stays acceptable.

### 8. MINOR: Something sits above the antenna, and the battery is close [F geometry, R RF]
- XIAO position: the body is at x 125.55–143.45, y 100.75–121.9. USB-C is at the bottom (y 121.8–123.4). The antenna end
  is the top edge, y ≈ 100.75, which is **0.8 mm inside the board edge** (y 99.95). No overhang or cut-out.
- The keepout "Anten XIAO" is x 128.1–140.9, y 100.0–104.6. It covers F.Cu and B.Cu and forbids tracks, vias and pour.
- Copper check: sampling found **no GND fill on either layer for y < 104.6 across x 124–145**. The first B.Cu fill appears
  at y 105 (x 127.7–130.3). The only nearby copper is:
  - the XIAO's own pins 7 (TFT_DC, 142.12/103.68) and 8 (TFT_CS, 126.88/103.68)
  - stubs outside the keepout x-range: TFT_DC B.Cu (140.8, 105.2)→(141.8, 104.2) and TFT_CS F.Cu →(126.4, 104.0)
  - an SOS_BTN via at (139.8, 106.4)

  This is clean.
- Above the antenna:
  - The AD8232 module outline (F.Fab right edge x 128.08) stops right at the keepout edge.
  - The round display module (F.Fab circle x 102–140.2, y 100.15–138.35, about 11–12 mm high) overlaps the left part of
    the antenna end (roughly x ≤ 133 for y 102–104.6).
  - The LiPo pouch ends at x 124.6, about 3.5 mm from the keepout.
- **[R]** Do a range test when fully assembled (already README TODO 7). The antenna position follows the design context.
  Confirm it on the real XIAO.

### 9. MINOR: There is no local decoupling at the module supply pins [F, R]
- The carrier board only has C1/C2 (at 2.9 and 4.6 mm from the XIAO 3V3 pin) and C3 (near the motor).
- The supply pins of the other modules are far from any capacitor along copper: U2 14 mm, AD8232 32 mm, U3 57 mm,
  display 64–73 mm. These modules normally carry their own 100 nF–10 µF capacitors. **[R]** Check this on the actual
  modules.
- Fix: a 0805 footprint (1–10 µF) at AD8232 pin 5 and at display VCC would be cheap insurance.

### 10. INFO: Wording
The task brief mentions a "Q1 base resistor", but Q1 is an AO3400A MOSFET, so R1 is a gate resistor.

---

## Items checked and OK [F]
- **Motor driver**:
  - D1 SS14 has its cathode (pad 1) on +3V3 and its anode on MOTOR_N, so the flyback orientation is correct. D1 is placed
    within 8.7 mm of Q1 drain and 6.9 mm of M1.2 along copper.
  - Q1 AO3400A: drain = MOTOR_N, source = GND, gate driven through R1 100 Ω with R2 100 kΩ pull-down to GND. The motor
    stays off while the XIAO boots. The part is logic-level at 3.3 V.
- **Power track widths**: all 0.5 mm, with vias of 0.3 mm drill / 0.9 mm pad (each via handles more than 1 A, so ample
  margin at ≤300 mA).

  | Net | F.Cu | B.Cu | Vias |
  |---|---|---|---|
  | +3V3 | 44 mm | 92 mm | 7 |
  | +5V | 2.7 mm | 4.5 mm | 1 |
  | VCHG | 9.2 mm | 4.2 mm | 1 |
  | MOTOR_N | 6.0 mm | 2.7 mm | 2 |
  | GND (tracks) | 86 mm | 25 mm | 16 |

  Signal tracks are 0.3 mm.
- **Charge path**: the topology is J2 → TVS → Schottky → XIAO 5V (pin 14), and the D5 back-feed block is correct. The
  VCHG pogo pin sits at 0 V while the watch is worn (D5 blocks it), so it is not powered toward the skin.
- **Antenna keepout**: implemented correctly on both layers. No copper, track or via inside it, and no GND fill north of
  y 104.6 near the XIAO.
- **Vias**: tented on both sides (setup `tenting front/back yes`).
- **Electrode pads**: E1/E2 are 9×16 mm and E3 is 8×9.6 mm, with mask opening = pad (mask margin 0).
- **GND fill settings**: island removal is set to "always", so no floating copper islands. Clearance 0.65 mm, thermal
  spokes 0.5 mm.
- **Under the motor**: no track or via on the B.Cu side (keepout x 128.3–138.9, y 124.2–134.8). MOTOR_N on B.Cu stays at x ≥ 140.4.
- **E3 (RA)**: on the top side, reached through a spring to a case button, so it is not in direct skin contact with the
  board. Its only close neighbour is the masked TFT_MOSI track at 0.38 mm (see finding 3).
- **SDN**: left open; the module has a 10k pull-up per the README (not verified by me) [R].
