# Báo cáo kiểm tra chéo mạch đồng hồ v2.2 (17/11/2026)

Thư mục được kiểm tra: `hardware/pcb_module_v2_2` (KiCad 10, mạch 43,7 x 45,8 mm, 2 lớp, 23 linh kiện).
Đây là lần **chỉ kiểm tra**: không sửa bất kỳ file thiết kế nào. Mọi lệnh ERC/DRC/xuất Gerber đều chạy trên bản sao trong thư mục tạm.

**Số agent đã chạy: 10.** Mỗi agent tự đọc file và tự chạy lại công cụ, không dùng kết quả cũ. Báo cáo gốc (tiếng Anh) nằm ở `agent_01.md` … `agent_10.md` trong cùng thư mục.

| Agent | Phạm vi | Kết quả |
|---|---|---|
| 01 | ERC, sơ đồ nguyên lý, chân XIAO, địa chỉ I2C | 0 nghiêm trọng, 1 lớn |
| 02 | DRC, kiểm tra nối đồng độc lập | 0 nghiêm trọng, 0 lớn |
| 03 | Footprint so với module thật | 0 nghiêm trọng, 0 lớn |
| 04 | Chồng tầng cơ khí, va chạm | 0 nghiêm trọng, 6 lớn |
| 05 | Đổi vị trí pogo J2 | 0 nghiêm trọng, 1 lớn |
| 06 | Silkscreen, bản vẽ lắp ráp | 0 nghiêm trọng, 1 lớn |
| 07 | File sản xuất (Gerber, khoan) | 0 nghiêm trọng, 0 lớn |
| 08 | Tính nhất quán của tài liệu | 0 nghiêm trọng, 0 lớn |
| 09 | Nguồn và toàn vẹn tín hiệu | 0 nghiêm trọng, 4 lớn |
| 10 | Đóng vai phản biện: có buộc phải nối dây thêm không | 0 nghiêm trọng, 3 lớn |

## 1. Kết luận chung

- **Không có lỗi Nghiêm trọng.** Cả 10 agent đều không thấy lỗi nào làm mạch chắc chắn hỏng hoặc buộc phải hàn dây.
- **Phần điện trên file sạch.** Kết quả này lặp lại ở 6 agent (01, 02, 05, 06, 08, 10):
  - ERC: 0 lỗi.
  - DRC (`--schematic-parity --refill-zones --severity-all`): 0 vi phạm, 0 chỗ chưa nối, 0 lệch sơ đồ.
  - Mọi net là một khối đồng liền. Không có đồng trôi nổi, không chập, không đầu track hở.
- **Gerber khớp bo hiện tại.** Bản xuất lại giống hệt `xuat/gerber`, chỉ khác dòng ngày giờ (agent 07, 08).
- **So với v2.1, netlist chỉ khác footprint J2** (agent 01, 08).
- **Các vấn đề còn lại chủ yếu là cơ khí và lắp ráp:** chiều cao chồng tầng, cổng USB-C, mặt tiếp xúc da, thứ tự hàn.
  Phần lớn **phụ thuộc vào số đo linh kiện thật** và đã có từ v2.1, không do bản v2.2 gây ra.

Cách phân loại mức độ:

- **Nghiêm trọng:** mạch chắc chắn hỏng, hoặc buộc phải nối dây hay sửa bo.
- **Lớn:** rủi ro cao làm hỏng chức năng hoặc không lắp được, cần xử lý hoặc đo trước khi đặt mạch.
- **Nhỏ:** thẩm mỹ, tài liệu, hoặc rủi ro thấp.

Cột "Loại bằng chứng" có hai giá trị:

- **[File]:** đã xác nhận bằng số đo trong file.
- **[Đo thật]:** phụ thuộc số đo linh kiện thật, cáp, hoặc vỏ.

## 2. Lỗi Nghiêm trọng

Không có.

## 3. Lỗi Lớn (12 mục)

| # | Vấn đề | Agent phát hiện | Bằng chứng | Loại bằng chứng |
|---|---|---|---|---|
| L1 | **Có thể không cắm được cáp USB-C vào XIAO sau khi lắp.** Cổng USB-C của U1 quay vào trong bo (mặt cổng ở y ≈ 123,35, cách mép 22,4 mm). Các linh kiện nằm trên đường đi của đầu cáp, kèm khoảng cách tới mặt cổng: D5 (chồng lấn 0,9 mm) 1,3 mm, D4 2,1 mm, D1 2,9 mm, C3 6,4 mm, R2 9,0 mm, Q1 9,6 mm, SW1 13,9 mm. Tâm cổng cao khoảng 5,1 mm, nên vỏ đầu cáp sẽ chạm diode SMA (cao 2,0–2,4 mm). Bước 11 trong README (nạp chương trình) lại đến sau bước 7 (hàn SW1), và pad SWD đã bị che từ bước 3. | 03, 04, 10 | Toạ độ U1, D1, D4, D5, SW1 trong `.kicad_pcb` | Vị trí: [File]. Có chạm hay không: [Đo thật], thử với cáp thật |
| L2 | **Chiều cao chồng tầng chưa khép kín: màn hình U5 có thể đè lên AD8232 U4.** U4 nằm gần trọn dưới vòng tròn màn hình; chân RA/LA/RL lọt vào trong vòng 0,55–1,30 mm. Đỉnh U4 cao khoảng 11,1–11,6 mm, hoặc 13,6–14 mm nếu dùng header cái cộng header đực. Màn hình chỉ cao khoảng 11–12 mm nên khe hở bằng 0 hoặc âm, dễ chập chân ECG/3V3/GND với mặt sau màn hình. Đuôi chân header XIAO dài khoảng 8,5 mm cũng chạm U4. Tổng độ dày khoảng 22–25 mm chưa tính vỏ. | 04, 10 (08 ghi TODO còn thiếu) | Vị trí U4, U5 trong `.kicad_pcb`; README nói "~8,5 mm" và "~11–12 mm" | Chồng lấn: [File]. Chiều cao: [Đo thật] |
| L3 | **Chân SDN của AD8232 (U4 pad 9) để hở.** Sơ đồ có cờ no-connect ở (180,34; 130,81); trên PCB pad nằm ở (101,9; 124,233). Datasheet trang 21 yêu cầu nối SDN lên nguồn nếu không dùng. Thiết kế dựa vào điện trở kéo lên 10k trên module CJMCU-8232, nhưng chưa ai đo. Nếu module không có điện trở này, ECG có thể tắt ngẫu nhiên và sẽ phải **hàn thêm dây**. Pad 3V3 gần nhất cách 10 mm. | 01, 10, 08 | `.kicad_sch` (180,34; 130,81) | [Đo thật], đo module |
| L4 | **Pogo J2 nằm ở mặt da: lồi 4 mm và chân GND sát điện cực E2 (RL).** Thân J2 nằm ở x 122,02–134,52, y 137,30–141,30, trên B.Cu. Pad GND J2.2 ở (129,54; 139,3), cách đồng E2 0,7 mm. Khi đeo, chân GND chạm da kéo cơ thể về 0 V. Dải vào của AD8232 là 0,2 V…+VS, CMRR chỉ được quy định ở 0,35–2,85 V, nên có thể bão hoà hoặc báo tuột điện cực sai. Pogo cao 4 mm, trong khi U2 cao khoảng 3 mm và U3 khoảng 2,4 mm, nên cảm biến nhịp tim và nhiệt độ sẽ cách da 1–1,6 mm nếu đáy vỏ phẳng. | 05, 09, 04 | Thân J2, E2 trong `.kicad_pcb` | Hình học: [File]. Ảnh hưởng: [Đo thật], thử ECG khi chạm GND |
| L5 | **Mối hàn trần ở mặt da nằm sát điện cực.** Khoảng cách mép–mép: E1 (LA) cách 14 mối hàn XIAO (gồm 3V3, 5V) 2,32 mm; E2 (RL) cách chân 5V của XIAO (U1.14) khoảng 0,8–1,0 mm, cách chân I2C/GND của U3 1,4 mm. Mồ hôi có thể đẩy LA vượt giới hạn DC ±300 mV và đưa nhiễu số vào ECG. Chưa có hướng dẫn cách điện mặt da. | 09, 04, 10 | Pad U1, U3 và E1, E2 trong `.kicad_pcb` | [File] |
| L6 | **Đường điện cực ECG chạy song song đường xung clock.** Đo lại khi vẽ hình (cùng lớp đồng, khe mép–mép < 1,0 mm): LA song song I2C_SCL 7,7 mm, khe nhỏ nhất 0,35 mm; RL song song TFT_SCK 9,6 mm, khe 0,41 mm; RA song song TFT_MOSI 7,0 mm, khe 0,69 mm. Nới tiêu chí lên khe < 2,0 mm thì được 10,5 / 11,2 / 15,3 mm. Số agent 09 báo trước đó (19,2 / 23,8 / 8,6 mm) không tái lập được: RL chỉ dài tổng cộng 22,9 mm. | 09 (đo lại) | Track trong `.kicad_pcb` | [File]; mức nhiễu thật: [Đo thật] |
| L7 | **Mọi tải đều lấy từ LDO 3V3 của XIAO.** Gồm motor, đèn nền luôn bật, xung LED MAX30102 và radio. Đỉnh khoảng 200–270 mA: ổn nếu LDO cỡ 600 mA, sát giới hạn nếu cỡ 200 mA. Đèn nền không tắt được vì chân BLK không tồn tại trên màn 7 chân. Pin khoảng 250 mAh dùng được khoảng 6–8 h. Dòng motor đi ngang điểm lấy nguồn của AD8232 (nhánh 3V3 dài 107 mm). | 09, 01, 02, 03 | Net +3V3, /TFT_BLK | Tải: [Đo thật]. Đi dây: [File] |
| L8 | **Pin LiPo đặt lên đuôi chân xuyên lỗ.** 13 mối hàn (U2 pad 1–8, U3 pad 4–8; agent 04 ghi nhầm là 12) nằm trọn trong vùng pin; U3 pad 3 lấn mép pin 0,38 mm. Keepout pin chỉ chặn footprint; có 37 via dưới pin, đều đã phủ mask. Các bước cắt sát chân, dán Kapton và lót xốp trong README phải coi là **bắt buộc**. | 04 | Vùng keepout pin, pad U2, U3 | [File] |
| L9 | **Màn hình 38 mm chỉ được giữ bằng một hàng 7 chân** (y 43,95). Tâm màn cách hàng chân 24,7 mm, mép xa cách 43,75 mm. Bo không có lỗ NPTH để bắt vít, cần miếng đệm tựa lên AD8232 hoặc vỏ đỡ. | 04 (08: thiếu TODO cố định bo) | U5 trong `.kicad_pcb`; file NPTH rỗng | [File] |
| L10 | **Thứ tự hàn dây pin chưa hợp lý.** Bước 2 hàn dây pin vào pad BAT dưới XIAO, nhưng tới bước 9 mới đặt pin. Hoặc pin có điện treo lủng lẳng suốt bước 3–8, hoặc phải nối dây sau (README không mô tả). Không có đầu nối hay công tắc; thay pin phải gỡ màn, AD8232 rồi XIAO. Đường dây dài khoảng 22–32 mm (README giả định 15–25 mm). Mối hàn BAT nằm trên C1/C2 (0805, chân 3V3/GND) trong khe khoảng 2,5 mm dưới XIAO, có thể chạm nhau. | 10, 03, 04 | README phần lắp ráp; vị trí C1, C2 dưới U1 | Thứ tự: [File]. Khe hở: [Đo thật] |
| L11 | **Bản vẽ lắp ráp ghi ngược cực tính sạc của J2.** Chữ Fab "+  -" thuộc footprint J2 bị lật xuống mặt dưới. Trong `xuat/lap_rap.pdf` trang 2, "+" nằm dưới pad 2 (GND, 129,54/139,30) còn "-" nằm dưới pad 1 (/VCHG, 127,00/139,30). Dấu "+" trên B.Silkscreen ở (124,9; 139,3) thì **đúng**, nên mạch in ra không sai, nhưng bản vẽ mâu thuẫn với mạch. | 06 | `xuat/lap_rap.pdf` trang 2; footprint `Pogo_TuTinh_2pin_P2.54` | [File] |
| L12 | **Đầu chân header XIAO phải quay đúng chiều.** Nếu đầu dài của header XIAO quay lên, đuôi chân (khoảng 8,5 mm) đâm vào đáy AD8232 ở x 125–128. README chỉ nói cắt chân phía mặt da. | 04, 10 | U1, U4 trong `.kicad_pcb` | [File] + [Đo thật] |

**Mục được nhiều agent cùng phát hiện:**

- L1: 3 agent (03, 04, 10)
- L2: 2 agent, cộng 08 ghi nhận TODO còn thiếu
- L3: 3 agent (01, 10, 08)
- L4: 3 agent (05, 09, 04)
- L5: 3 agent (09, 04, 10)
- L7: 4 agent (09, 01, 02, 03)
- L10: 3 agent (10, 03, 04)
- L12: 2 agent (04, 10)

## 4. Lỗi Nhỏ (48 mục)

### Sơ đồ, nguồn và tín hiệu

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N1 | Net /TFT_BLK (XIAO D3 → U5 pad 8) đi tới pad không có chân thật (màn 7 chân). Phí một GPIO; có thể dùng D3 cho SDN hoặc RST. | 01, 02, 03, 06, 08, 10 | [File] |
| N2 | RST màn hình nối cứng 3V3, không reset phần cứng được. | 01 | [File] |
| N3 | SW1 (SOS) dùng chân D9 = SPI MISO. `SPI.begin()` có thể bỏ mất pull-up, nên firmware phải đặt `INPUT_PULLUP` sau khi khởi tạo màn. | 01 | [File] |
| N4 | Điện trở kéo lên I2C chỉ có trên module. Jumper kéo lên của MAX30102 phải để ở 3,3 V. | 01 | [Đo thật] |
| N5 | Ký hiệu TVS D4 ghi chân A1/A2, không thấy cực tính trên sơ đồ in. Cực tính thực tế vẫn đúng. | 01 | [File] |
| N6 | TVS D4 cách J2 khoảng 13,3 mm và một via (README nói "ở pogo"). Đi dây vòng GND dài hơn 20 mm. | 05, 09 | [File] |
| N7 | `docs/tmp117.pdf` là sai datasheet; U3 là MAX30205 và chưa có datasheet trong docs. | 01 | [File] |
| N8 | MAX30205 chạy ở 3,3 V, sát mức tối đa. | 01 | [File] |
| N9 | VCHG chỉ đi qua một via 0,3 mm. Vẫn đủ dòng, chỉ là không có via dự phòng. | 05 | [File] |
| N10 | GND đổ đồng bị chia thành nhiều mảnh (F.Cu 20, B.Cu 13). Vùng Q1/C3/TVS không có via khâu; đường về GND dài khoảng 55 mm. | 09 | [File] |
| N11 | Thiếu tụ lọc cạnh chân nguồn module: AD8232 cách tụ gần nhất 32 mm, màn hình 64–73 mm. | 09 | [File] |
| N12 | Màn hình phủ một phần đầu anten XIAO (x ≤ 133) và pin cách anten 3,5 mm. Keepout vẫn sạch; cần đo tầm BLE (README TODO 7). | 09 | [Đo thật] |
| N13 | Motor chung nguồn 3V3 với AD8232 nên có thể gây nhiễu ECG khi rung. | 01, 09 | [Đo thật] |

### Pogo J2

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N14 | Sau khi lắp, không còn thấy dấu cực tính: chữ "+" và "SAC" nằm trong thân pogo, không có "−". Nếu nam châm không chặn cắm ngược 180°, D4 sẽ dẫn toàn bộ dòng sạc. | 05 | [Đo thật] |
| N15 | Via và track nằm dưới thân pogo: TFT_DC, +3V3, ECG_LOD, TFT_BLK, VCHG. Tất cả đã phủ mask; chỉ là vấn đề nếu đế pogo có kim loại hở. | 05 | [File] |
| N16 | Lỗ khoan 1,0 mm của J2 cần đối chiếu với đường kính chân pogo thật. | 05 | [Đo thật] |
| N17 | Chữ "J2" lấp đầy khe 1,85 mm giữa J2 và pad màn hình. | 05 | [File] |
| N18 | Không có model 3D pogo nên ảnh 3D không thể hiện chiều cao 4 mm. | 05 | [File] |
| N19 | Nam châm pogo cách motor 2,8 mm; cần kiểm tra đầu sạc ăn khớp và motor vẫn quay. | 05 | [Đo thật] |

### Footprint và cơ khí

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N20 | Toạ độ 9 lỗ AD8232 đều là bội số inch chẵn (giống file thiết kế SparkFun), không phải đo bằng thước kẹp. Nên in 1:1 và đặt module thật lên thử. | 03 | [Đo thật] |
| N21 | Khoảng cách hai hàng MAX30102: footprint 10,16 mm, README v1.3 ghi đo được 10 mm. Vẫn nằm trong dung sai lỗ. | 03 | [Đo thật] |
| N22 | Thứ tự chân GC9A01 và số 24,7 mm chỉ ghi "đã xác nhận", không có ảnh hay số đo lưu lại. | 03 | [Đo thật] |
| N23 | CJMCU-30205 giữ nguyên footprint v1.3 nhưng repo không có bằng chứng v1.3 đã lắp và chạy. | 03 | [Đo thật] |
| N24 | Đồng E3 cách đầu mạch bảo vệ (PCM) của pin 0,75 mm. Chiều dài lò xo RA vẫn chưa xác định (khoảng 17–19 mm nếu tiếp xúc ở mặt trên vỏ). | 04 | [File] + [Đo thật] |
| N25 | Góc AD8232 lòi ra ngoài góc bo bo tròn khoảng 0,8 mm; chỉ ảnh hưởng thành vỏ. | 04 | [File] |
| N26 | Ghi chú "úp" trong `kich_thuoc.py` dễ hiểu nhầm là lật mặt. Footprint chỉ đúng khi AD8232 để mặt linh kiện lên trên. | 10 | [File] |
| N27 | BOM và README gợi ý header cái "1×9", nhưng lỗ AD8232 xếp hình chữ L nên chỉ lắp được 1×3 + 1×6. | 10 | [File] |
| N28 | Sau khi lắp không còn chạm được nút reset và pad SWD/RST của XIAO. | 10 | [File] |
| N29 | Màn hình hàn sau cùng; mối hàn chỉ với tới được từ mép bo, khe giữa U3, J2 và mép bo khá hẹp. | 10 | [File] |

### File sản xuất

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N30 | Lớp hoàn thiện ENIG không có trong dữ liệu gửi xưởng (gbrjob ghi `"Finish": "None"`). Phải tự chọn ENIG khi đặt JLC. | 07 | [File] |
| N31 | Độ nở mask ở E1/E2/E3 bằng 0, nên mask có thể lấn nhẹ lên mép pad (sai số khoảng ±0,05 mm). | 07 | [File] |
| N32 | Hai dòng chữ silk "v2.2 11/2026" và "cat chan + Kapton" cao 0,8 mm, JLC khuyên tối thiểu 1,0 mm. | 07 | [File] |

### Silkscreen và bản vẽ lắp ráp

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N33 | `min_silk_clearance` = 0, nên DRC "0 cảnh báo silk" không nói lên nhiều. Đường kẻ ở y = 104,5 và chữ "20.5 x 30 x 5.5 mm" chỉ cách pad U2 0,12–0,13 mm (JLC khuyên ≥ 0,15 mm). | 06, 08 | [File] |
| N34 | `lap_rap.pdf` khó đọc: tỉ lệ 1:1 trên A4, silk màu vàng nhạt, chữ Fab đè nhau (C1/C2, D2/D3, nhãn AD8232, GC9A01, SW1). | 06 | [File] |
| N35 | `lap_rap.pdf` thiếu giá trị Q1 (không có "AO3400A") và không ghi tên U2/U3 ở trang 2. | 06 | [File] |
| N36 | U5 không có nhãn chân trên silk, chỉ có pad vuông số 1. | 06 | [File] |
| N37 | U1 không có dấu USB hay chân 1 trên silk; header 2x7 vẫn cắm xoay 180° được. | 06 | [File] |
| N38 | Chữ "D3" cách pad 1 của U3 chỉ 0,21 mm; "R1" dính sát silk của D1, dễ đọc nhầm. | 06 | [File] |

### Tài liệu

| # | Vấn đề | Agent | Loại bằng chứng |
|---|---|---|---|
| N39 | Sơ đồ ghi pin "5 x 20 x 30 mm", trong khi README, BOM và silk ghi 5,5 × 20,5 × 30. | 08 | [File] |
| N40 | Ghi chú trong sơ đồ vẫn gọi D3 là đèn nền (pad 8) mà không nói pad này không dùng; ý "pull-up I2C nằm trên module" bị lặp hai lần. | 08 | [File] |
| N41 | Danh sách TODO trong README thiếu các việc còn mở: đo SDN của AD8232, cố định bo trong vỏ, xác nhận chiều cao chồng tầng, thiết kế vỏ cho pogo lồi 4 mm. | 08 | [File] |
| N42 | README nói v2.1 "giữ nguyên", nhưng `pcb_module_v2/*.kicad_pro` và `pcb_module/*.kicad_pro` đã bị KiCad thêm thiết lập ERC mặc định. Thiết kế không đổi. | 08 | [File] |
| N43 | Mô tả trong bảng thư viện đã cũ ("XIAO cắm header", "pad hàn dây"); tên footprint XIAO có chữ "DeCam" dù XIAO hàn thẳng. | 08 | [File] |
| N44 | Chú thích script không khớp code: `gen_pcb.py` nhắc tới chữ 0,8 mm nhưng đều là 1,0 mm; `PHIEN_BAN` trong `ap_quy_tac_xuong.py` thay "v2.2" bằng "v2.2", tức không làm gì. | 08 | [File] |
| N45 | BOM ngoài mạch thiếu miếng đệm khoảng 2,5 mm cho XIAO mà bước 3 lắp ráp có nhắc tới. | 08 | [File] |
| N46 | `xuat/pcb_chong_tang_module.png`: nhãn "L0 XIAO (USB)" đè lên "E1 LA", và một pad che mất một phần nhãn "L0 SOS". | 08 | [File] |
| N47 | README ghi chữ phiên bản nằm dưới pin, nhưng thực tế ở (27,0; 42,3), giữa J2 và hàng chân màn hình. | 08 | [File] |
| N48 | Footprint filter của E1, E2, E3, J2, M1 không khớp (luật này đang để ignore). Chỉ là thẩm mỹ. | 02 | [File] |

## 5. Những điểm đã xác nhận đúng (nhiều agent kiểm tra độc lập)

- **Chân XIAO:** khớp sơ đồ chân thật của Seeed: I2C ở D4/D5, SCK ở D8, MOSI ở D10, ECG OUTPUT ở D0 (chân analog), pad 1 = D0 ở đầu USB (01, 03).
- **Địa chỉ I2C:** MAX30102 ở 0x57, MAX30205 ở 0x48, không trùng (01, 03).
- **Báo tuột điện cực:** LO+/LO- gộp qua D2/D3 với R3 100k xuống GND, diode đúng chiều. Mức sau diode khoảng 2,85 V, cao hơn ngưỡng 2,3 V (01).
- **Mạch motor:** Q1 AO3400A đúng thứ tự G-S-D; R1 100 Ω, R2 100k; diode xả D1 đúng chiều (01, 06, 09).
- **Đường sạc:** pogo → D5 SS14 → chân 5V của XIAO; D5 chặn ngược đúng chiều; đường 0,5 mm đủ dòng (01, 05, 09).
- **Footprint:**
  - U2 và U3 không bị soi gương so với v1.3.
  - 9 lỗ AD8232 khớp `kich_thuoc.py` và v2.1.
  - Thứ tự chân màn hình RST CS DC SDA SCL GND VCC đúng, không soi gương.
  - Lỗ 1,0 mm / pad 1,6 mm, vành khuyên 0,30 mm.
  - (03, 10)
- **Luật thiết kế:** track 0,30/0,50 mm, khe 0,25 mm, via 0,9/0,3 mm, đồng cách mép 0,4 mm, đều đạt chuẩn JLC 2 lớp (02, 07).
- **Đóng gói Gerber:** zip đủ 14 file; viền bo kín, 43,7 x 45,8 mm; 78 via, 55 lỗ linh kiện; NPTH rỗng là đúng (07, 08).
- **Điện cực:** E1, E2 (mặt dưới) và E3 (mặt trên) có mở mask, không có paste, không có via trong vòng 0,5 mm, không có silk đè lên (07).
- **Silkscreen:** đủ 23 ref, đúng mặt, mặt dưới đã lật gương. Ref cao 1,0 mm, nét 0,20 mm (06).
- **J2:** vị trí khớp README, `gen_pcb.py`, BOM và file khoan; không còn track hay lỗ thừa ở vị trí cũ (05, 08).
- **Mặt bằng:** `kiem_tra_kich_thuoc.py` chạy 2598 điều kiện, 0 lỗi. Script này chỉ kiểm tra va chạm trên mặt phẳng, không kiểm tra chiều cao (03, 04, 08).
- **Keepout anten XIAO:** sạch ở cả 2 lớp (02, 04, 09).

## 6. Những việc cần đo hoặc thử trên linh kiện thật trước khi đặt mạch

1. **SDN của AD8232:** đo xem module có điện trở kéo lên không (L3).
2. **Chiều cao thật:** header AD8232, đuôi chân XIAO, mặt sau màn hình (L2, L12).
3. **Cáp USB-C:** cắm thử cáp thật với XIAO đặt trên miếng đệm cạnh D4/D5 (L1), hoặc nạp firmware trước bước 3, hoặc dùng BLE OTA.
4. **Pogo:** chiều cao và đường kính chân thật; nam châm có chặn cắm ngược không (L4, N14, N16).
5. **ECG khi có GND chạm da và khi motor rung** (L4, L6, N13).
6. **LDO 3V3 của XIAO:** dòng tối đa thật (L7).
7. **Tầm BLE** khi đã lắp màn và pin (N12).

Báo cáo gốc của từng agent: `agent_01.md` … `agent_10.md` trong thư mục này.

## 7. Hình minh hoạ từng lỗi Lớn

Thư mục `hinh_loi/` có 12 hình `loi_01.png` … `loi_12.png`, mỗi hình ứng với một lỗi L1–L12. Mỗi hình gồm:

- mặt bằng phóng to vẽ đúng tỉ lệ từ dữ liệu thật của `dong_ho_module_v2_2.kicad_pcb`, có thước mm;
- hình định vị trên toàn bo;
- mặt cắt chiều cao (L1, L2, L4, L8, L9, L12), biểu đồ ngân sách dòng 3V3 (L7), dòng thời gian lắp ráp (L10), hoặc ảnh cắt từ `lap_rap.pdf` đặt cạnh hình đúng (L11);
- ba dòng cuối: sai gì, loại bằng chứng [File]/[Đo thật], cần đo hay cần làm gì.

Mọi chiều cao, kích thước đầu cáp và dòng tải đều là **giả định** và được ghi rõ như vậy trên hình.
