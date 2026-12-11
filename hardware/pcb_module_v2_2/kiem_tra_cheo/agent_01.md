# Cross-check agent 01: ERC and schematic correctness (rev 2.2)

Date: 2026-11-17. Tools: KiCad 10.0.7 `kicad-cli` and the pcbnew Python bundled with KiCad. I re-ran every tool myself and did not rely on the README's results.
Scratch outputs are in `C:\Users\Admin\AppData\Local\Temp\claude\d17f97cdf0645e21\146effb1-a1ab-4727-ac0b-cc421e77fe87\scratchpad\kt\a01\`:
`erc.rpt`, `v22.net`/`v21.net` (exported netlists), `v22.txt`/`v21.txt` (parsed nets), `pads.txt` (PCB pad to net dump), `drc.rpt`.
I modified no project file. This report is the only file I wrote in the project.

## 1. Tool results (re-run)

| Check | Result |
|---|---|
| `kicad-cli sch erc --severity-all` | 0 errors, 0 warnings, 0 exclusions (`erc_exclusions` is empty in the .kicad_pro). Four checks are set to *ignore* in the project: single_global_label, four_way_junction, simulation_model_issue, footprint_filter. None of them hides anything real. The schematic has no global labels, and all 19 local labels connect to 2 or more pins. |
| Core rules (pin_not_connected, pin_not_driven, power_pin_not_driven, wire/label_dangling) | All are left at **error**, so none was relaxed. |
| `pcb drc --schematic-parity --severity-all` (report only, board not saved) | 0 violations, 0 unconnected, 0 parity issues. |
| PCB pad-to-net dump vs netlist | Every pad of all 23 footprints carries the netlist net (manual comparison of `pads.txt` against `v22.txt`). |
| v2.1 vs v2.2 netlist diff | **The only difference is the J2 footprint** (`Pogo_2pad_P2.54_TAM` changed to `Pogo_TuTinh_2pin_P2.54`). Nets, pin assignments and values are identical, so there are no unintended schematic changes. |

## 2. Findings

### F1 – Major (depends on the real module): AD8232 SDN left unconnected (U4 pad 9, net `unconnected-(U4-SDN-Pad9)`)
- Evidence: there is a no-connect flag at sch (180.34, 130.81). On the PCB, U4 pad 9 at (101.90, 124.23) has no net.
- The AD8232 datasheet (docs/AD8232.pdf, p.21) says: "when not using this feature, permanently tie SDN to +VS". It specifies no internal pull-up, and SDN has VIL 0.5 V and VIH 2.1 V (p.6).
- The design therefore relies entirely on the CJMCU-8232 module having its own pull-up. The README and the schematic note both say "module has 10k pull-up – measure to confirm". This has **not been measured**. If the module has no pull-up, SDN floats and the AD8232 may randomly enter shutdown. ECG would be flat or intermittent, while LO+/LO- may still read plausibly.
- Fix options: (a) measure the module's SDN-to-3V3 resistance before ordering; or (b) route pad 9 to +3V3 (pad 5 of the same column, 10 mm away); or better, (c) route it to **D3**. D3 is currently wasted on the non-existent BLK pin (see F2). That gives firmware-controlled ECG shutdown (<200 nA) and needs only one track change. Option (b) or (c) costs nothing even if the module does have the pull-up.

### F2 – Minor (confirmed from files): TFT_BLK (D3) goes to a pad with no physical pin
- Evidence: U5 footprint `Display_GC9A01_8chan` pad 8 at (131.26, 143.95), net /TFT_BLK, which is U1 pad 4 (D3) at (142.12, 111.30). The real display is a 7-pin module (RST CS DC SDA SCL GND VCC), and the README and schematic note both say pad 8 is unused.
- Effect: the net is electrically a stub. ERC/DRC cannot flag it because the symbol has 8 pins. It is harmless, but it wastes the only spare GPIO and leaves the backlight always on, with no backlight power control.
- Recommendation: reuse D3 for AD8232 SDN (F1) or for display RST (F3). If neither is wanted, remove the pad to avoid confusion at assembly.

### F3 – Minor (confirmed from files; behaviour depends on the real module): display RST tied permanently to +3V3
- Evidence: U5 pin 1 RST is on net +3V3 (pad 1 at (113.48, 143.95)). The schematic note says firmware uses RST = -1.
- The GC9A01 can work with power-on reset plus software reset (0x01). However, a hardware reset is then impossible: if the controller latches up (ESD at the wrist, or a brown-out during a motor pulse), the only recovery is a full power cycle. RST also rises together with VCC, so it is never held low after power-up.
- Recommendation: drive RST from D3 if D3 is not used for SDN, or accept this knowingly.

### F4 – Minor (firmware dependent; confirmed pin mapping): SOS button on D9 = SPI MISO
- Evidence: net /SOS_BTN is U1 pad 10 (D9/MISO) plus SW1 pin 1, with SW1 pin 2 to GND and no external pull-up. Firmware relies on INPUT_PULLUP.
- On the XIAO nRF52840 Arduino cores, `SPI.begin()` assigns D9 as SPIM MISO, and the nrfx SPIM init reconfigures the pin (input, default no pull). Any `pinMode(D9, INPUT_PULLUP)` done **before** `SPI.begin()` (or before the TFT library's init) is overwritten, which leaves the button input floating.
- Recommendation: call `pinMode(D9, INPUT_PULLUP)` after the display init (and re-check that it survives), or add a 100k pull-up footprint. Verify on the real board.

### F5 – Minor (depends on real part): motor and AD8232 share the XIAO 3V3 rail
- Evidence: net +3V3 includes M1.1, D1.K, C3, U4.5 (AD8232 3.3V), U2, U3 and U5, all fed from U1 pin 12 (3V3 output of the XIAO regulator).
- A 1027 motor draws roughly 60–90 mA, with higher start-up current. It shares the regulator with the display and the BLE radio, and switching it injects noise into the AD8232 supply and ADC reference. C3 (10 µF) at the motor helps.
- Recommendation: firmware should not vibrate during ECG capture. Check the XIAO 3V3 rail droop with the motor, display and BLE all active.

### F6 – Minor (depends on real part): I2C pull-up levels exist only on the modules
- Evidence: /I2C_SDA and /I2C_SCL connect only U1 D4/D5, U2 and U3, with no board pull-ups (intentional, per the notes).
- The black MAX30102 module has a solder jumper that selects the pull-up rail (1.8 V or 3.3 V). With the 1.8 V setting, VIH of the nRF52840 (0.7 × VDD ≈ 2.3 V) is not met. The README says to keep the jumper at 3V3, and that it was tested on a breadboard. This is OK as long as the assembly step "keep pull-up jumper at 3V3" is followed. Combined pull-ups (module plus CJMCU) should be about 3–5 kΩ, which is acceptable for 100/400 kHz.

### F7 – Minor / informational (confirmed from files)
- **D4 SMAJ5.0A** is unidirectional. The KiCad stock symbol names its pins A1/A2, which makes polarity unclear on the printed schematic. Pin 1 is the cathode and sits on D_SMA pad 1 = /VCHG at (131.60, 127.00), with pad 2 on GND. **Polarity is correct.** Assembly must still put the band on pad 1.
- **U2 INT unconnected:** firmware must poll the MAX30102 FIFO. Acceptable.
- **docs/tmp117.pdf is the wrong datasheet** for U3. U3 is a MAX30205 (CJMCU-30205), and no MAX30205 datasheet is in docs/. Address 0x48 for A2=A1=A0=GND is correct per the MAX30205 address table (0x90 write).
- **MAX30205 supply range is 2.7–3.3 V.** At the XIAO 3V3 output it sits at the top of that range. The schematic note "never 5 V" is correct.
- **D5 (SS14) reverse leakage:** while USB-C is plugged in, a small leakage current reaches the exposed pogo pins. This is harmless (µA level), noted only for completeness.

No Critical issues found.

## 3. Checked and found OK

- **XIAO pin mapping (U1) vs the real Seeed XIAO nRF52840 Sense:**
  - Symbol pins: 1–7 = D0–D6, 8 = D7/RX, 9 = D8/SCK, 10 = D9/MISO, 11 = D10/MOSI, 12 = 3V3, 13 = GND, 14 = 5V.
  - Footprint geometry: XIAO rotated 180° with USB toward +y. Pad 1 (D0) is at bottom-right (142.12, 118.92) and pad 14 (5V) at bottom-left (126.88, 118.92), so both are at the USB end, as on the real board. Pad 8 (D7) is at top-left. Rows are 15.24 mm apart at 2.54 mm pitch. This matches the official pinout (USB-up top view: left D0..D6, right 5V, GND, 3V3, D10, D9, D8, D7).
  - I2C: SDA = D4, SCL = D5. SPI: SCK = D8, MOSI = D10. The display gets DC = D6, CS = D7, and its SDA/SCL labels = MOSI/SCK.
  - ECG_OUT is on D0/A0, which is analog-capable (AIN0).
  - BAT pads are not in the schematic, by design (wires go directly to the XIAO underside pads).
- **I2C addresses:** MAX30102 0xAE/0xAF gives 7-bit 0x57 (MAX30101 datasheet Table 14, same as MAX30102). MAX30205 is 0x48. No conflict, and no conflict with the XIAO's internal IMU, which is on a separate internal bus.
- **LO+/LO- OR circuit:**
  - Wiring: D2 anode on LO_P, D3 anode on LO_N, both cathodes on ECG_LOD, R3 100k to GND, into D1. Both SOD-323 pad 1 = K.
  - Logic level: LO high (~3.3 V) minus about 0.45 V gives ~2.85 V at ~30 µA, which is above nRF VIH ≈ 2.3 V.
  - DC leads-off mode (module AC/DC tied low) uses both LO pins, so the OR is correct.
- **Motor driver:**
  - Q1 AO3400A (SOT-23): pin 1 G = MOTOR_G, pin 2 S = GND, pin 3 D = MOTOR_N. This is the correct AO3400A pinout.
  - R1 100 Ω gate series resistor from D2, R2 100k gate pull-down (motor off during boot).
  - D1 SS14 flyback: K on +3V3, A on MOTOR_N. Correct orientation.
  - M1: + = +3V3 (square pad 1), - = drain.
  - Logic-level drive: Vgs(th) ≤ 1.45 V, so 3.3 V drive is fine.
- **Charge path:**
  - J2 pin 1 (/VCHG) goes through D5 SS14 (A = VCHG, K = +5V) to XIAO pin 14 (5V/VBUS). J2 pin 2 is GND.
  - D4 TVS clamps VCHG to GND (Vrwm 5.0 V).
  - D5 blocks USB VBUS from back-feeding the pogo pins. With reversed pogo polarity, the TVS conducts forward and D5 blocks, so the XIAO is protected.
  - The ~0.4 V Schottky drop still leaves ≈ 4.5 V for the BQ25101.
  - The real pogo polarity is still an open TODO (pad 1 square = +).
- **Power flags:** PWR_FLAG on +5V (sch 97.79, 170.18) and on GND (97.79, 185.42). +3V3 is driven by the U1 3V3 power_out pin. The ERC power checks are therefore meaningful.
- **Decoupling:** C1 10 µF and C2 100 nF at the XIAO 3V3, C3 10 µF at the motor.
- **Display (U5) pin order and nets:** pads 1–7 = RST(+3V3), CS, DC, SDA(MOSI), SCL(SCK), GND, VCC(+3V3). This matches the stated real module order. Pad 1 (square) is at left/min-x when the board is viewed from the top.
- **MAX30102 (U2):** VIN/SDA/SCL/GND on the top row and GND/RD/IRD/INT on the bottom row. Nets are correct, and both GND pads are tied. RD and IRD are no-connect.
- **CJMCU-30205 (U3):** VCC, GND, SDA, SCL, OS (NC), A0/A1/A2 = GND. These nets are correct. The pin order relies on the v1.3 footprint, which was validated on real hardware.
- **AD8232 (U4) 9-hole mapping:** RA = E3, LA = E1, RL = E2 (RL is the right-leg drive electrode), plus GND, 3.3V, OUTPUT, LO-, LO+ and SDN (F1).
- **Single-pin nets:** only the 5 intentional no-connects (U2 RD/IRD/INT, U3 OS, U4 SDN), each with an explicit no-connect flag. The /TFT_BLK stub is covered in F2. No unintended unconnected pins.
- **BOM vs schematic:** xuat/bom.csv reflects the new J2 footprint.
