# Mạch in đồng hồ – bản 2.2 "không dây nối" (KiCad)

Bản 2.2 (17/11/2026). Mạch 2 lớp **43,7 × 45,8 mm = 2001 mm²**, cùng kích thước và bố trí với bản 2.1.
Mọi module hàn/cắm thẳng vào mạch, mọi lưới đi bằng đường mạch. Dây còn lại: **2 dây pin** (hàn thẳng vào pad
BAT+/BAT- mặt dưới XIAO) và **2 dây của motor** (hàn thẳng vào 2 pad M1).

Bản 2.1 (`../pcb_module_v2/`) và bản 1.3 (`../pcb_module/`) giữ nguyên, không sửa.

Kiểm tra bằng KiCad 10.0.7: **ERC 0 lỗi, 0 cảnh báo; DRC (`--schematic-parity --severity-all`) 0 lỗi, 0 cảnh báo (kể cả lụa đè đồng / lụa chồng lụa), 0 chỗ chưa nối, 0 lỗi khớp sơ đồ. Script `cong_cu/kiem_tra_kich_thuoc.py`: 2598 điều kiện, 0 lỗi**

## Bản 2.2 khác bản 2.1

| | Bản 2.1 | Bản 2.2 |
|---|---|---|
| Pogo sạc J2 | Footprint TẠM `Pogo_2pad_P2.54_TAM`, chỉ 2 pad, tại (32,5; 37,5) | Đã đo pogo thật: `Pogo_TuTinh_2pin_P2.54`, thân 12,5 × 4,0 mm (cao ~4 mm) vẽ trên Fab, courtyard và lụa, dấu "+" cạnh pad 1. Dời về (27,0; 39,3) mặt dưới: pad 1 (127,00; 139,30), pad 2 (129,54; 139,30) toạ độ KiCad, thân x 122,02–134,52, y 137,30–141,30 |
| Tên linh kiện | Ở lớp Fab (không in) | **In trên lụa** mặt có linh kiện (mặt dưới: B.SilkS, chữ lật gương), cao 1,0 mm, đặt sát linh kiện theo bảng `REFPOS` trong `cong_cu/gen_pcb.py`. Fab vẫn giữ một bản tên; R/C/D in giá trị ở F.Fab |
| Chữ lụa mặt dưới | "SAC +", "RL", "MAT DA" | "SAC" nằm trong viền thân pogo, "RL" cạnh E2, "MAT DA" giữa U2 và E2 (không đè thân pogo) |
| Kiểm tra tự động | – | Thêm: thân pogo (+0,3 mm) không chứa chân xuyên lỗ khác, không đè E1/E2/E3, vòng motor, viền U2/U3 |
| Ghi chú | Màn, pogo còn "cần kiểm tra" | Cập nhật theo linh kiện thật (xem mục Module); khung tên: "Dong ho suc khoe - module", rev 2.2, "Be mat ENIG" |

Sơ đồ nguyên lý (lưới, gán chân) **không đổi** so với bản 2.1. Đường mạch được đi lại toàn bộ vì J2 dời chỗ.

## Mở bằng KiCad

Mở `dong_ho_module_v2_2.kicad_pro`. Ký hiệu và footprint riêng nằm trong `lib/`.

| File | Nội dung |
|---|---|
| `dong_ho_module_v2_2.kicad_sch` | Sơ đồ nguyên lý 1 trang A3, khối A–H |
| `dong_ho_module_v2_2.kicad_pcb` | PCB 2 lớp, đã đi dây và đổ GND hai mặt |
| `lib/` | Ký hiệu và footprint riêng (XIAO, AD8232 9 lỗ, màn GC9A01, MAX30102, CJMCU-30205, điện cực, nút SOS, pogo, motor) |
| `xuat/so_do_nguyen_ly.pdf` | Bản in sơ đồ |
| `xuat/bom.csv` | Linh kiện trên mạch (xuất từ sơ đồ) |
| `xuat/bom_ngoai_mach.csv` | Vật tư ngoài mạch: pin, header/chân dài, motor, nút, pogo, lò xo RA, Kapton… |
| `xuat/gerber_dong_ho_module_v2_2.zip` | Gerber + file khoan (cũng có trong `xuat/gerber/`) |
| `xuat/lap_rap.pdf` | Bản vẽ lắp ráp: trang 1 mặt trên (F.Fab + F.SilkS), trang 2 mặt dưới lật gương (B.Fab + B.SilkS) |
| `xuat/pcb_mat_tren.png`, `xuat/pcb_mat_duoi.png`, `xuat/pcb_mat_duoi_3d.png` | Ảnh 3D (module không có mô hình 3D, chỉ thấy pad và chữ lụa) |
| `xuat/pcb_chong_tang_module.png` | Viền các module chồng lên mạch theo 3 tầng |
| `cong_cu/` | Script tạo sơ đồ, footprint, đi dây, kiểm tra kích thước (xem `cong_cu/README.md`) |

## Gán chân XIAO nRF52840 Sense (không đổi)

| Chân | Tín hiệu | Nối tới |
|---|---|---|
| D0 (A0) | ECG_OUT | OUTPUT của AD8232 (lỗ 6) |
| D1 | ECG_LOD | LO+ và LO- gộp qua D2, D3 (1N4148WS), R3 100k kéo xuống. **D1 = 1 khi tuột điện cực** |
| D2 | MOTOR_EN | Cổng Q1 AO3400A qua R1 100 Ω, R2 100k kéo xuống |
| D3 | TFT_BLK | Pad 8 của màn – **không dùng** (module 7 chân, đèn nền luôn sáng). Đường mạch vẫn còn, không ảnh hưởng |
| D4 / D5 | I2C SDA / SCL | MAX30102 (0x57) và MAX30205 (0x48). Không có điện trở kéo lên trên mạch: dùng điện trở trên module (đã đo chạy tốt ở 3,3 V trên breadboard) |
| D6 / D7 | TFT_DC / TFT_CS | Màn GC9A01 |
| D8 / D10 | TFT_SCK / TFT_MOSI | Màn GC9A01 (SCL / SDA của màn) |
| D9 | SOS_BTN | Nút SW1 nối GND, firmware bật `INPUT_PULLUP` |
| 3V3 | +3V3 | 4 module, motor (qua Q1), RST của màn |
| 5V | +5V | Từ pogo sạc J2 qua SS14 (D5); TVS SMAJ5.0A (D4) ở chân pogo |
| BAT+ / BAT- (mặt dưới XIAO) | pin | 2 dây pin 502030 hàn thẳng, không đi qua mạch |

Firmware: màn khởi tạo với chân RST = -1 (RST nối cứng 3V3), không điều khiển đèn nền.

## Module và trạng thái footprint

| Ký hiệu | Linh kiện | Trạng thái |
|---|---|---|
| U1 | Seeed XIAO nRF52840 Sense, 2 × 7 chân, hai hàng cách 15,24 mm | đã xác nhận (như bản 2.1) |
| U2 | MAX30102 đen 2 × 4 (không mã), mặt da. **Giữ cầu hàn kéo lên ở 3V3** | đã xác nhận – footprint đã dùng đúng trên mạch v1.3 |
| U3 | CJMCU-30205 (MAX30205), 1 × 8, **mặt chip hướng ra da** | đã xác nhận – footprint đã dùng đúng trên mạch v1.3 |
| U4 | AD8232 đỏ CJMCU-8232, 9 lỗ đo trên module thật: 1 RA, 2 LA, 3 RL (hàng trên x 19,05/16,51/13,97); 4 GND, 5 3V3, 6 OUTPUT, 7 LO-, 8 LO+, 9 SDN (cột trái, bước 2,54 từ y 10,033) | đã xác nhận. SDN để hở: module có điện trở kéo lên 10k – **đo SDN với 3,3 V để chắc chắn** |
| U5 | Màn tròn GC9A01 1,28" module 7 chân. Nhìn mặt màn trái → phải: **RST CS DC SDA SCL GND VCC** (pad 1–7). Pad 8 BLK không dùng | đã xác nhận thứ tự chân trên module thật; hàng chân cách tâm màn 24,7 mm |
| J2 | Pogo sạc nam châm 2 chân (đã cắt tai): thân 12,5 × 4,0 mm, cao ~4 mm, 2 chân hàn bước 2,54 mm giữa thân. Pad 1 (vuông, dấu "+") = +5V sạc (VCHG), pad 2 = GND | đã đo. **Cực + của pogo/sạc thật chưa kiểm** (xem TODO) |
| E1 / E2 | Điện cực LA / RL: pad đồng lộ 9 × 16 mm mặt da (ENIG) | đã xác nhận |
| E3 | Điện cực RA: pad đồng lộ 8 × 9,6 mm mặt trên, góc trái dưới. **Hàn 1 chân lò xo/pogo lên E3** để chạm nút kim loại trên vỏ | pad đã xác nhận; chiều dài lò xo TẠM (chờ chiều cao vỏ) |
| SW1 | Nút 6 × 6 × 7,5 góc vuông, mép phải | **TẠM** (chưa mua nút): 4 chân 6,5 × 4,5 mm, lỗ 1,0 mm |
| M1 | 2 pad dây motor rung 1027 | **TẠM**: bước 4,0 mm |

Script `cong_cu/kiem_tra_kich_thuoc.py` kiểm tự động: khoảng cách cả 36 cặp pad AD8232, bước pad và khoảng cách tới
tâm màn, hai hàng XIAO, anten gần mép và vùng cấm sâu ≥ 4,6 mm không có E1/dây/via, pin cách thân XIAO ≥ 1 mm, pad AD8232
cách pin, không linh kiện dán trong 3 mm dưới đầu USB-C, không chân xuyên lỗ nằm dưới module mặt da / motor / **thân
pogo**, **thân pogo không đè E1/E2/E3, motor, U2/U3**, không dây/via mặt dưới dưới motor, màn không che nút SOS và pad RA.

## Bố trí (nhìn từ mặt trên, gốc góc trên-trái, mm)

Xem `xuat/pcb_chong_tang_module.png`. Ba tầng ở mặt trên:

- **L0 (sát mạch)**
  - Pin 502030 nằm dọc ở vùng x 4,1–24,6, y 4,5–34,5 (viền lụa, chữ "PIN 502030"). **Đầu PCM quay xuống**
    (mũi tên "PCM" trên lụa); 2 dây pin luồn sang phải, vào dưới thân XIAO, hàn vào BAT+/BAT-.
  - XIAO ở mép phải (x 25,6–43,4; y 0,8–21,8), cách pin 1 mm, **đầu anten ở mép trên**, USB-C quay xuống trong mạch.
    Vùng cấm đồng dưới anten: x 28,1–40,9, y 0–4,6 (cả hai lớp, không dây, không via).
  - C1 10 µF, C2 100 nF nằm **dưới thân XIAO** (khe 2,5 mm), sát chân 3V3; tên C1/C2 in ngay trên 2 tụ.
  - Dưới XIAO: chừa trống 3 mm dưới đầu USB-C (rộng 9 mm). D5 SS14 đứng dọc bên trái chỗ đó; D4 SMAJ5.0A, D1 SS14,
    C3 10 µF, Q1, R1, R2 (motor) từ y ≥ 25; pad M1 ở mép phải.
  - Dải dưới pin: D2, D3, R3 (LO+/LO-), chữ phiên bản "v2.2 11/2026".
  - Góc trái dưới: **E3 – pad RA 8 × 9,6 mm** (lộ đồng, ENIG) + lò xo RA, cách đầu PCM của pin ~0,8 mm: dán Kapton lên
    đầu PCM. Góc phải dưới: **SW1 nút SOS**, núm bấm nhô ra mép phải.
- **L1 – module AD8232** cắm trên header cái/chân đực ~8,5 mm ở góc trên-trái; thân module (28 × 35) nằm trên pin
  và một phần XIAO. Cột lỗ GND…SDN ở mép trái (x 1,9), hàng RA/LA/RL ở mép trên (y 1,5).
- **L2 – màn GC9A01** trên cùng, tâm (21,1; 19,25), hàng chân ở y 43,95. Màn không che SW1 và E3.
  Màn cao ~11–12 mm so với mạch (trên AD8232): dùng header đực chân dài 1 × 7.

**Mặt dưới (mặt da):**
- MAX30102 (U2) góc trên-trái, tâm cảm biến (14,1; 10,6), hàng VIN SDA SCL GND ở phía trên.
- CJMCU-30205 (U3) xoay dọc, bên trái phía dưới, chân ở x 15,0.
- E1 (LA) 9 × 16 mm **giữa 2 hàng chân XIAO**, ngoài vùng cấm anten; E2 (RL) 9 × 16 mm giữa U3 và motor.
- Motor 1027 (Ø10 mm, dày 2,7 mm) dán ở tâm (33,6; 29,5) – chữ "MOTOR" trên lụa mặt dưới; lớp đồng dưới chỗ
  motor không có dây và via.
- **J2 pogo sạc** ở dải dưới cùng, giữa U3 và nút SOS: thân x 22,0–34,5, y 37,3–41,3 (dưới E2 0,7 mm, trên hàng chân
  màn 1,85 mm). Chữ "SAC" trong viền thân, dấu "+" cạnh pad 1.
- Không có chân xuyên lỗ nào nằm dưới module mặt da, điện cực, motor hay thân pogo (script kiểm tra).
- Điện cực E1/E2 phẳng với mạch, còn U2/U3/motor/pogo nhô ra 1,5–4 mm: vỏ cần gờ nhô hoặc lò xo/nút kim loại để
  E1, E2 chạm da.

## Thứ tự lắp ráp

Tên linh kiện in trên lụa: mặt trên C1–C3, R1–R3, D1–D5, Q1, U1, U4, U5, SW1, E3; mặt dưới U2, U3, E1, E2, J2, M1.
Bản vẽ lắp ráp: `xuat/lap_rap.pdf`. Chân của U2, U3 (mặt da) được hàn từ mặt trên và nằm sát chân XIAO/AD8232, nên hàn
XIAO và đế AD8232 trước.

1. Hàn linh kiện dán mặt trên: C1, C2 (dưới chỗ XIAO) trước, rồi D1, D4, D5, Q1, R1, R2, R3, C3, D2, D3
   (vạch cực của diode và chấm chân 1 của Q1 in trên lụa).
2. **Hàn sẵn 2 dây pin** 502030 vào BAT+ (đỏ) / BAT- (đen) ở mặt dưới XIAO (chưa nối pin, hoặc cách điện kỹ đầu dây).
   Phải làm trước vì sau khi XIAO nằm trên mạch thì không với tới pad này.
3. Hàn XIAO bằng 2 hàng chân của nó, kê đệm ~2,5 mm (để C1/C2 và dây pin lọt bên dưới), dây pin luồn ra phía pin.
   Cắt sát chân ở mặt da.
4. Hàn đế header 9 chân (hoặc chân đực dài) cho AD8232 (chưa cắm module). Cắt sát chân ở mặt da.
5. Hàn module mặt da: MAX30102 (U2, áp sát, pad vuông = VIN, giữ cầu hàn kéo lên ở 3V3) và CJMCU-30205 (U3, mặt chip
   hướng ra da), hàn từ mặt trên. **Cắt sát chân ở mặt trên** (nằm trong vùng pin), dán Kapton phủ mối hàn.
6. **Sau U3** mới hàn J2 pogo ở mặt dưới: đặt nửa pogo vào viền lụa, **pad vuông / dấu "+" = cực + sạc** (đo cực của
   pogo và bộ sạc thật trước khi hàn), hàn 2 chân từ mặt trên, cắt sát chân.
7. Hàn SW1 nút SOS (mép phải), dây motor vào M1 (+ = dây đỏ, pad vuông), dán motor mặt dưới.
8. Hàn chân lò xo/pogo RA lên pad E3 (mặt trên, giữa pad), chiều dài theo chiều cao vỏ tại E3.
9. Đặt pin (PCM quay xuống, dán Kapton lên đầu PCM vì sát pad RA), lót mút mỏng, dán băng keo 2 mặt.
10. Tháo giắc 3,5 mm của module AD8232 rồi cắm/hàn module lên đế.
11. Hàn màn GC9A01 cuối cùng bằng header đực chân dài 1 × 7 (pad 1 = RST, pad vuông, bên trái khi nhìn mặt màn;
    pad 8 để trống), sau khi nạp thử firmware.

## BOM

- `xuat/bom.csv`: linh kiện trên mạch, xuất từ sơ đồ (E1, E2, E3 là pad đồng, không mua).
- `xuat/bom_ngoai_mach.csv`: vật tư không có trên sơ đồ – pin 502030, header cái 1×9 (hoặc 1×3 + 1×6) cao ~8,5 mm
  hoặc chân đực dài cho AD8232, **header đực chân dài 1×7 cho màn**, motor 1027, nút 6×6×7,5 góc vuông,
  **pogo nam châm (đã đo 12,5 × 4 mm)**, **chân lò xo/pogo cho RA**, Kapton, mút, băng keo 2 mặt, dây mảnh.

## Đặt mạch ở xưởng

- Gửi `xuat/gerber_dong_ho_module_v2_2.zip`. 2 lớp, FR4 1,6 mm, đồng 1 oz, đặt **từng mạch rời, không ghép panel**.
- **Bề mặt ENIG phải ghi trong đơn đặt hàng** (Gerber không chứa thông tin này). E1, E2, E3 là đồng lộ chạm da.
- File `…-NPTH.drl` **rỗng là đúng**: bản 2.x không có lỗ không mạ. Chỉ có lỗ mạ 0,3 mm (via) và 1,0 mm.
- Lụa hai mặt (mặt dưới có tên linh kiện và chữ lật gương – đúng khi nhìn từ mặt dưới).

## Quy tắc thiết kế (theo bảng tiêu chuẩn của xưởng, như bản 2.1)

| Thông số | Bản 2.2 |
|---|---|
| Số lớp, độ dày | 2 lớp, FR4 1,6 mm, đồng 1 oz |
| Dây tín hiệu / dây nguồn | 0,3 mm / 0,5 mm |
| Khoảng cách dây-dây, pad-pad, dây-pad | ≥ 0,25 mm |
| Phủ đồng GND cách dây/pad khác lưới | 0,65 mm |
| Đồng tới mép bảng | 0,4 mm |
| Via | lỗ 0,3 mm, pad 0,9 mm |
| Pad xuyên lỗ | lỗ 1,0 mm, pad 1,6 mm |
| Chữ lụa | cao ≥ 0,8 mm (tên linh kiện 1,0 mm), nét chữ và nét vẽ 0,2 mm; chữ nhỏ viết không dấu |

## Số liệu

| | Bản 1.3 | Bản 2.1 | Bản 2.2 |
|---|---|---|---|
| Kích thước | 50 × 62 mm | 43,7 × 45,8 mm | 43,7 × 45,8 mm |
| Tổng chiều dài dây đồng | 943 mm | 1063 mm | 1045 mm |
| Số via (kể cả via khâu GND) | 97 | 77 | 78 |
| Dây điện rời | 17 sợi + pin, motor, nút, RA | 2 dây pin + 2 dây motor | 2 dây pin + 2 dây motor |

## TODO – việc còn mở

1. **Nút SOS SW1**: chưa mua nút. Footprint TẠM 4 chân 6,5 × 4,5 mm, lỗ 1,0 mm – đo nút góc vuông thật (khoảng cách
   chân, chân nào nối nhau, vị trí núm) rồi sửa `SOS_DOC`, `SOS_NGANG` trong `cong_cu/kich_thuoc.py`.
2. **Motor M1**: bước 2 pad TẠM 4,0 mm – đo motor thật (dây phải dài ≥ ~5 mm từ mép motor tới pad).
3. **Lò xo RA**: chiều dài chân lò xo/pogo hàn trên E3 chưa chọn – cần chiều cao vỏ tại vị trí E3.
4. **Dây pin 502030**: chiều dài dây (~15–25 mm từ đầu PCM tới BAT+/BAT- dưới XIAO) và vị trí pad BAT+/BAT- trên XIAO
   thật cần kiểm.
5. **Cực pogo**: đo xem chân nào của pogo thật / bộ sạc là + rồi hàn đúng vào pad vuông (dấu "+").
6. **Nửa pogo nào gắn trên đồng hồ**: đề xuất dùng nửa có tiếp điểm phẳng (không lò xo) trên đồng hồ, nửa lò xo ở
   dây sạc – mặt da phẳng hơn, không vướng.
7. **Tầm phát BLE**: anten XIAO bị màn và AD8232 che một phần từ phía trên – thử tầm phát khi đã lắp đủ.
8. ~~Điện trở kéo lên I2C~~ – **đã xong**: đo chạy tốt ở 3,3 V trên breadboard.

## Tạo lại

Chạy các script trong `cong_cu/` theo `cong_cu/README.md` (gen_fp, gen_sch, netlist, gen_pcb ~20 phút, sua_sau_di_day,
ap_quy_tac_xuong, kiem_tra_kich_thuoc), rồi trong thư mục này (cmd, `set CLI="C:\Program Files\KiCad\10.0\bin\kicad-cli.exe"`):

```
%CLI% sch erc --severity-all dong_ho_module_v2_2.kicad_sch
%CLI% pcb drc --schematic-parity --refill-zones --save-board --severity-all dong_ho_module_v2_2.kicad_pcb
%CLI% sch export pdf -o xuat/so_do_nguyen_ly.pdf dong_ho_module_v2_2.kicad_sch
%CLI% sch export bom -o xuat/bom.csv --fields "Reference,Value,Footprint,${QUANTITY},Description" --group-by Value,Footprint dong_ho_module_v2_2.kicad_sch
%CLI% pcb export gerbers -l "F.Cu,B.Cu,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts" -o xuat/gerber/ dong_ho_module_v2_2.kicad_pcb
%CLI% pcb export drill --excellon-separate-th --generate-map --map-format gerberx2 -o xuat/gerber/ dong_ho_module_v2_2.kicad_pcb
%CLI% pcb render --side top --width 1568 --height 1176 -o xuat/pcb_mat_tren.png dong_ho_module_v2_2.kicad_pcb
%CLI% pcb render --side bottom --width 1568 --height 1176 -o xuat/pcb_mat_duoi.png dong_ho_module_v2_2.kicad_pcb
%CLI% pcb render --side bottom --rotate "-35,0,25" --perspective --width 1568 --height 1176 -o xuat/pcb_mat_duoi_3d.png dong_ho_module_v2_2.kicad_pcb
%CLI% pcb export pdf --mode-single -l "F.Fab,F.SilkS,Edge.Cuts" --ibt -o xuat/lap_rap_tren.pdf dong_ho_module_v2_2.kicad_pcb
%CLI% pcb export pdf --mode-single -l "B.Fab,B.SilkS,Edge.Cuts" --mirror --ibt -o xuat/lap_rap_duoi.pdf dong_ho_module_v2_2.kicad_pcb
"C:\Program Files\KiCad\10.0\bin\python.exe" cong_cu\ve_chong_tang.py
```

Ghép 2 trang lắp ráp thành `xuat/lap_rap.pdf` (PyMuPDF: `pymupdf.open()` + `insert_pdf` từng file) rồi xoá 2 file
lẻ. Nén `xuat/gerber/` thành `xuat/gerber_dong_ho_module_v2_2.zip`
(PowerShell: `Compress-Archive -Path xuat\gerber\* -DestinationPath xuat\gerber_dong_ho_module_v2_2.zip -Force`).
