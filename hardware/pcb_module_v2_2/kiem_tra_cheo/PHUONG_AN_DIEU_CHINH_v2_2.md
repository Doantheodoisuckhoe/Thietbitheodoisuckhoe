# Phương án điều chỉnh cho 12 lỗi Lớn của mạch v2.2 (17/11/2026)

Tài liệu này **chỉ là đề xuất**, chưa sửa file thiết kế nào. Mỗi lỗi có vài phương án; phương án tôi đề xuất được đánh dấu ★. Anh/chị chọn phương án nào thì tôi mới làm phương án đó.

Ba loại thay đổi:

- **[PCB]:** sửa mạch in, phải xuất lại Gerber.
- **[Lắp ráp/README]:** chỉ sửa hướng dẫn lắp hoặc vật tư.
- **[Vỏ/FW]:** xử lý bằng thiết kế vỏ hoặc firmware.

Hình minh hoạ cho từng lỗi nằm trong `hinh_loi/loi_XX.png`.

---

## L1 – Cáp USB-C có thể không cắm được vào XIAO

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Dời D4 (TVS) và D5 (SS14) ra khỏi đường cắm**, đặt ở mặt trên cạnh pogo J2 (vùng x ≈ 122–128, y ≈ 136–141, dưới màn). D1 xoay hoặc dời sát mép phải, ra ngoài dải x 128,5–140,5. | [PCB] | Mở đường cho đầu cáp. Đồng thời sửa luôn lỗi Nhỏ N6: TVS đang cách pogo 13 mm, dời xong sẽ chỉ còn khoảng 2–3 mm. Phải đi lại dây VCHG, +5V và MOTOR_N. |
| B | Giữ nguyên mạch. Nạp firmware qua USB **trước bước 3** (XIAO chưa hàn), sau đó cập nhật bằng BLE OTA. | [Lắp ráp/FW] | Không sửa mạch. Nhưng khi lắp xong sẽ không cắm USB được nữa; nếu OTA lỗi thì phải gỡ màn. |
| C | Thử cắm cáp thật trên bo đã lắp. Nếu không cắm được thì gọt bớt vỏ nhựa đầu cáp, hoặc dùng cáp đầu nhỏ (đầu cáp mỏng ≤ 5,5 mm). | [Đo thật] | Rẻ nhưng không chắc chắn. |

Đề xuất: **A + B**. Sửa mạch để cắm được USB; vẫn nạp sẵn firmware có OTA cho chắc.

## L2 – Màn U5 có thể đè lên AD8232 U4

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Hạ thấp AD8232:** hàn module bằng chân đực có đệm nhựa thấp, sao cho đáy module chỉ cao hơn mặt pin khoảng 0,5–1 mm (đệm Kapton/xốp lót trên pin). Đáy module khoảng 6–6,5 mm, đỉnh khoảng 8,5–9 mm, nên khe tới đáy màn (~11 mm) còn khoảng 2 mm. Tháo giắc 3,5 mm như bước 10. | [Lắp ráp/README] | Không sửa mạch, cả cụm mỏng đi khoảng 2 mm. Cần đo pin thật (5,5 mm) và chiều dày module có linh kiện. |
| B | Nâng màn lên: dùng header 1×7 chân dài hơn để đáy màn khoảng 13 mm. | [Lắp ráp] | Dễ làm, nhưng đồng hồ dày thêm khoảng 2 mm và màn càng "treo" xa (nặng thêm lỗi L9). |
| C | Lật AD8232: mặt linh kiện quay xuống pin. | – | Không làm được, vì footprint chỉ đúng khi mặt linh kiện quay lên (xem N26). |

Đề xuất: **A**. Trong mọi trường hợp đều dán Kapton ở mặt sau màn.

## L3 – Chân SDN của AD8232 (U4 pad 9) để hở

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Nối U4 pad 9 vào chân XIAO D3:** đổi tên net /TFT_BLK thành /ECG_SDN; bỏ nối tới U5 pad 8, vì màn 7 chân không có chân BLK. Firmware kéo D3 lên mức CAO khi đo ECG và xuống THẤP để tiết kiệm pin. | [PCB] + [FW] | Không cần hàn dây, tiết kiệm được khoảng 170 µA khi không đo, và tận dụng D3 đang bị bỏ phí (N1). Lúc khởi động D3 thả nổi; nếu module có điện trở kéo lên thì vẫn chạy bình thường. |
| B | Nối U4 pad 9 cứng lên +3V3 (đi đồng xuống pad 5, cách 10,16 mm, cùng cột). | [PCB] | Đơn giản, AD8232 luôn bật. |
| C | Giữ nguyên và đo module thật: có điện trở kéo lên thì không cần làm gì. | [Đo thật] | Rủi ro: module khác lô có thể không có điện trở này. |

Đề xuất: **A**. Vẫn nên đo module thật trước.

## L4 – Pogo J2 ở mặt da: lồi 4 mm, chân GND sát E2

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Thiết kế vỏ:** pogo nằm trong một hốc ở đáy vỏ, mặt tiếp điểm thấp hơn mặt đáy khoảng 0,3–0,5 mm nên không chạm da. U2/U3/E1/E2 lộ qua cửa sổ hoặc gờ nhô của đáy vỏ để chạm da. Firmware không đo ECG khi đang sạc (đọc +5V qua cảm biến VBUS của XIAO nếu có). | [Vỏ/FW] | Không sửa mạch. Cần thiết kế đáy vỏ có bậc. |
| B | Dời J2 ra xa E2 hơn, ví dụ sát mép dưới bên phải (x ≈ 130–138, y ≈ 142–145). | [PCB] | Bớt rủi ro GND chạm sát điện cực, nhưng vẫn lồi 4 mm. Vùng đó chật (SW1, hàng chân màn). |
| C | Dùng loại pogo thấp hơn (2–2,5 mm). | [Mua] | Phải đo lại footprint. |

Đề xuất: **A** (có thể thêm C nếu mua được pogo thấp).

## L5 – Mối hàn trần ở mặt da nằm sát E1/E2

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Bắt buộc cách điện mặt da:** cắt sát chân, dán Kapton (hoặc quét keo phủ mạch / sơn móng tay trong suốt) toàn bộ mặt da, chừa E1, E2, cửa sổ cảm biến U2 và mặt chip U3. Đưa thành một bước trong README. | [Lắp ráp/README] | Rẻ, hiệu quả. |
| B | Đáy vỏ che kín mặt da, chỉ khoét cửa sổ ở E1, E2, U2, U3. | [Vỏ] | Nên làm cùng A. |
| C | Thu nhỏ E1/E2 để tăng khoảng cách tới chân XIAO và U3 (ví dụ E2 rộng 9 → 7 mm). | [PCB] | Điện cực nhỏ hơn thì tín hiệu yếu hơn một chút. |

Đề xuất: **A + B**.

## L6 – Đường ECG chạy song song đường clock

Đo lại trong file: LA–SCL 7,7 mm, RL–SCK 9,6 mm, RA–MOSI 7,0 mm; khe nhỏ nhất 0,35–0,69 mm.

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A | Đi lại 3 đoạn đó cho khe ≥ 1 mm, hoặc chuyển đoạn ECG sang lớp khác, có GND đổ đồng chắn giữa. | [PCB] | Sạch nhất, nhưng phải đi lại dây ở vùng chật dưới U2/U5. |
| B ★ | **Giữ nguyên mạch, xử lý bằng firmware:** không vẽ màn và không đọc I2C trong lúc lấy mẫu ECG; dùng lọc số 0,5–40 Hz. Đo thử trên bo thật, nếu còn nhiễu thì làm A ở lần sửa sau. | [FW] + [Đo thật] | Không tốn công sửa mạch. Khoảng song song ngắn (7–10 mm) nên nhiễu có thể chấp nhận được. |

Đề xuất: **B**. Nếu anh/chị muốn sửa luôn vì mạch chưa đặt, tôi làm **A**.

## L7 – Mọi tải dùng chung LDO 3V3 của XIAO

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Thêm tụ:** tụ 47–100 µF (1206/tantalum) cạnh motor M1 và Q1; tụ 10 µF + 100 nF sát chân 3V3 của AD8232 (U4 pad 5). Có thể thêm điện trở 10–22 Ω hoặc ferrite nối tiếp trên nhánh 3V3 của AD8232 để tạo lọc RC. | [PCB] | Giảm sụt áp khi motor khởi động và giảm nhiễu ECG. Cần chỗ cho 2–3 linh kiện SMD. |
| B ★ | **Firmware:** cho motor khởi động mềm bằng PWM; không cho motor rung trong lúc đo ECG; giảm dòng LED MAX30102 (chọn khoảng 7–12 mA thay vì 50 mA). | [FW] | Không tốn gì. |
| C | Cấp motor từ pin (VBAT). | – | Không làm được nếu không hàn dây, vì pad BAT nằm dưới XIAO và không có chân. |

Đề xuất: **A + B**. Trước đó, đo dòng thật và tra mã LDO trên XIAO.

## L8 – Pin LiPo đặt đè lên đuôi chân của U2/U3

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Bắt buộc:** cắt sát chân, mài phẳng mối hàn, dán 2 lớp Kapton và lót xốp 0,5 mm trước khi đặt pin. Ghi rõ là bắt buộc trong README (trên lụa đã có chữ "cat chan + Kapton"). | [Lắp ráp/README] | Rẻ. |
| B | Thêm tấm FR4/nhựa mỏng 0,3–0,5 mm lót dưới pin. | [Vật tư] | Chắc chắn hơn A, dày thêm 0,5 mm. |

Đề xuất: **A** (thêm B nếu vỏ còn chỗ).

## L9 – Màn 38 mm chỉ được giữ bởi một hàng 7 chân

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Thêm miếng xốp/cao su dán hai mặt** dày vừa khe hở, đặt dưới phía xa của màn (phía trên đầu anten và AD8232), có lót Kapton. Ghi vào README. | [Lắp ráp/README] | Rẻ, đỡ được màn. |
| B ★ | **Vỏ có gờ** đỡ mép màn hoặc kính, để lực ấn đi vào vỏ chứ không vào chân. | [Vỏ] | Nên làm cùng A. |
| C | Thêm 2 lỗ NPTH để bắt cột đỡ hoặc vít. | [PCB] | Bo không còn chỗ trống phù hợp; không khuyến nghị. |

Đề xuất: **A + B**.

## L10 – Thứ tự hàn dây pin chưa hợp lý, thay pin phải gỡ cả bo

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **Thêm cặp đầu nối nhỏ trên dây** (JST 1.25 mm hoặc micro 1.0 mm đực/cái): bước 2 hàn dây kèm nửa đầu nối vào XIAO; pin có sẵn nửa còn lại; bước 9 mới cắm pin. Dán Kapton lên C1/C2 trước khi hàn XIAO. | [Lắp ráp/Vật tư] | Không có điện trong lúc hàn, thay pin chỉ cần rút đầu nối. Không sửa mạch, vẫn đúng luật "chỉ pin và motor được dùng dây". Cần chỗ khoảng 4 × 6 × 3 mm cho đầu nối cạnh pin. |
| B | Giữ hàn thẳng, nhưng bước 2 bọc kín hai đầu dây, đến bước 9 mới hàn dây vào tab PCM của pin. | [README] | Không tốn vật tư, nhưng hàn trực tiếp vào tab pin có rủi ro, và thay pin vẫn khó. |

Đề xuất: **A**. Cần xem mặt dưới XIAO thật để biết vị trí pad BAT so với C1/C2.

## L11 – Bản vẽ lắp ráp ghi ngược cực tính sạc của J2

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | Sửa footprint `Pogo_TuTinh_2pin_P2.54`: thay chữ Fab "+  -" bằng hai chữ riêng "+" (cạnh pad 1) và "−" (cạnh pad 2). Sửa tương tự cho `Motor_1027_2pad_P4.0_TAM`. Xuất lại `lap_rap.pdf`. | [PCB, chỉ lớp Fab] | Không đổi đồng, Gerber gần như giữ nguyên. |
| B | Bỏ hẳn chữ Fab "+ -", chỉ dùng dấu "+" trên lụa. | [PCB, chỉ lớp Fab] | Đơn giản hơn A. |

Đề xuất: **A**.

## L12 – Đuôi chân header XIAO có thể đâm vào đáy AD8232

| | Phương án | Loại | Ưu / nhược |
|---|---|---|---|
| A ★ | **README:** hàn XIAO với đầu ngắn của header quay lên trên XIAO, sau đó cắt sát chân phía trên mối hàn (≤ 1 mm). Kiểm tra khe tới đáy AD8232 trước khi cắm AD8232. | [Lắp ráp/README] | Không sửa mạch. |
| B | Dán Kapton ở đáy AD8232, vùng x 125–128. | [Lắp ráp] | Làm thêm cho chắc. |

Đề xuất: **A + B**. Lưu ý: nếu chọn L2-A (hạ AD8232 xuống còn ~6 mm) thì càng **bắt buộc** cắt sát chân XIAO.

---

## Tóm tắt các lựa chọn cần anh/chị quyết định

| Lỗi | Đề xuất | Có sửa PCB? |
|---|---|---|
| L1 | A + B: dời D4/D5 (và D1) ra khỏi đường cắm USB; nạp FW trước, dùng OTA | Có |
| L2 | A: hạ AD8232 xuống sát pin | Không |
| L3 | A: nối SDN vào D3 (bỏ BLK) | Có |
| L4 | A: hốc pogo trong vỏ, không đo ECG khi sạc | Không |
| L5 | A + B: cách điện mặt da, vỏ có cửa sổ | Không |
| L6 | B: xử lý bằng FW, đo thử (hoặc A nếu muốn sửa luôn) | Không / Có |
| L7 | A + B: thêm tụ motor và AD8232; khởi động mềm, giảm dòng LED | Có |
| L8 | A: cắt chân + Kapton + xốp bắt buộc | Không |
| L9 | A + B: xốp đỡ màn và gờ vỏ | Không |
| L10 | A: đầu nối nhỏ trên dây pin | Không |
| L11 | A: tách chữ "+" và "−" trên Fab | Có (chỉ lớp Fab) |
| L12 | A + B: header XIAO đầu ngắn lên, cắt sát chân | Không |

Nếu chọn hết các đề xuất ★, mạch sẽ có một bản **v2.3** với 4 nhóm thay đổi: dời D4/D5/D1, nối SDN vào D3, thêm 2–3 tụ, và sửa chữ Fab. Phần còn lại là sửa README, vật tư và vỏ.
