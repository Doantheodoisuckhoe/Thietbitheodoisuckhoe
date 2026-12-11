# Thiết kế: ước lượng huyết áp bằng PAT (đồng hồ + app)

Ngày 28/11/2026. Trạng thái: **chờ MINH duyệt**. Chưa có dòng code nào được viết.

## 1. Mục đích

Trong buổi bảo vệ, **thầy cô trong hội đồng đeo thử** đồng hồ và thấy số huyết áp do hệ thống **tính thật**
từ sóng ECG và sóng mạch (PPG). Không cần đạt độ chính xác của thiết bị y tế. Số phải hợp lý, gần máy đo bắp tay,
và luôn ghi là "ước lượng".

Huyết áp trước đây được xếp vào "hướng phát triển" (`TOM_TAT_DO_AN.md`). Bản này đưa nó vào demo.

## 2. Mục tiêu, không làm, coi là thất bại

**Mục tiêu**
- Một người lạ (thầy cô) đo được trong khoảng 2 phút:
  1. đo máy bắp tay;
  2. nhập 2 số vào app;
  3. hiệu chuẩn 30 giây;
  4. đo 30 giây và ra số.
- Số hiện trên app và trên màn tròn của đồng hồ.
- App lưu hiệu chuẩn theo **từng người**, nên trong buổi bảo vệ nhiều thầy cô thử lần lượt được.
- Mỗi kết quả đo và mỗi lần hiệu chuẩn được **tải lên Firebase**. Web người thân có thêm mục
  "Huyết áp (ước lượng)" (sửa ngày 28/11 theo yêu cầu của MINH).

**Không làm**
- Không đo liên tục. Chỉ đo khi người đeo chạm điện cực 30 giây.
- Không có cảnh báo huyết áp cao hoặc thấp. Không gửi SMS về huyết áp.
- Không tải sóng PPG lên Firebase, chỉ tải con số. Sóng ECG của lần đo vẫn được tải như mọi lần đo ECG.
- Không hiệu chuẩn nhiều điểm. Không đổi tần số lấy mẫu PPG (100 mẫu/giây).
- Không sửa `firmware/ble_suc_khoe_ota/` và `firmware/ble_suc_khoe/`.

**Coi là thất bại, dù code vẫn chạy**
- Hiện số giả, số cố định, hoặc số khi tín hiệu xấu. Khi đó phải hiện "không đo được, đo lại".
- Làm hỏng các chức năng đang chạy: nhịp tim, SpO2, nhiệt độ, ECG, SOS, té ngã, OTA, màn hình.
- Số nhảy vô lý trước hội đồng, ví dụ tâm thu 60 hoặc 230.

## 3. Ràng buộc

- **Board demo là v3** (`T:\my-pcb-project\dong_ho_v3`). Khác với board v2.2 mà firmware hiện tại đang khớp chân:
  - D3 = ECG_LO– (ngõ ra của AD8232), không phải đèn nền;
  - D1 = ECG_LO+ nối thẳng, không qua diode;
  - màn GC9A01 không có chân BLK.
  - Các chân còn lại giống nhau: A0 ECG, D2 motor, D4/D5 I2C, D6 DC, D7 CS, D8 SCK, D9 SOS, D10 MOSI.
- **"Không đụng code cũ"** (ý MINH):
  - Làm trong một thư mục sketch mới, chép từ `ble_suc_khoe_ota`. Code mới để trong file riêng.
  - Bản chép chỉ thêm các dòng nối liệt kê ở mục 6.2, cộng phần sửa D3 cho v3. MINH đã đồng ý sửa phần D3 khi chọn board v3.
  - App cũng làm theo kiểu này: file mới, cộng vài dòng nối trong `dong_ho.dart` và `main.dart`.
- **Phần cứng:**
  - MAX30102 ở mặt da đọc 100 mẫu/giây qua FIFO.
  - Chân INT của MAX30102 không nối, nên không biết chính xác lúc lấy mẫu. Phải tự gắn mốc thời gian (mục 7.2).
  - Điện cực RA, LA, RL theo board v3.
- **Thời gian:** nộp báo cáo 14/12/2026. Ngày bảo vệ chưa có. Bản đo thử phải xong sớm để còn đo thật trên người.
- Thiết bị là nguyên mẫu nghiên cứu, **không phải thiết bị y tế**.

## 4. Các cách đã cân nhắc

| Cách | Nội dung | Được | Mất | Kết luận |
|---|---|---|---|---|
| **1. App tính** | Đồng hồ gửi thêm sóng PPG có mốc thời gian trong lúc đo ECG. App tìm đỉnh R (dùng lại `ecg.dart`), tìm chân sóng mạch, tính PAT, đổi ra mmHg, rồi gửi kết quả xuống đồng hồ để hiện | Giống cách nhịp tim từ ECG đang làm. Thuật toán viết bằng Dart, có unit test. Lưu hiệu chuẩn nhiều người dễ. Thêm ít code firmware | Chỉ có số khi app đang kết nối. Điện thoại tính, không phải đồng hồ | **MINH chọn** |
| 2. Đồng hồ tự tính | Firmware tự tìm đỉnh R, chân sóng mạch, lưu hiệu chuẩn vào flash | "Đồng hồ tự đo" | Viết lại Pan-Tompkins bằng C, khó gỡ lỗi, phải chen vào ngắt ECG, quản lý nhiều người trên đồng hồ khó. Rủi ro cao với thời gian còn lại | Bỏ |
| 3. Chỉ dùng PPG | Ước lượng huyết áp từ hình dạng sóng mạch, không cần ECG | Không phải chạm điện cực | Không phải PAT như đề cương. Khó bảo vệ cơ sở khoa học | Bỏ |

## 5. Cách dùng khi demo

```
Thầy cô đeo đồng hồ (cảm biến MAX30102 áp vào cổ tay)
1. App: Huyết áp (ước lượng) → "+ Người mới" → nhập tên
2. Đo bằng máy bắp tay, nhập Tâm thu / Tâm trương → bấm "Hiệu chuẩn"
3. Chạm điện cực 30 giây (giống đo ECG). Đồng hồ hiện "DA HIEU CHUAN"
4. Bấm "Đo huyết áp" → chạm điện cực 30 giây
5. App hiện 118 / 76 mmHg. Đồng hồ hiện màn HUYET AP trong 10 giây
```

Gợi ý kịch bản (MINH quyết): sau khi hiệu chuẩn, mời thầy cô đứng lên ngồi xuống 15–20 lần, rồi đo **cùng lúc**
bằng đồng hồ và máy bắp tay để thấy đồng hồ theo được xu hướng tăng. Đo lại ngay sau hiệu chuẩn thì gần như
chắc chắn ra đúng số máy bắp tay, nên cách đó không chứng minh được gì.

## 6. Firmware

### 6.1 Thư mục và file

```
firmware/ble_suc_khoe_huyet_ap/
  ble_suc_khoe_huyet_ap.ino   chép nguyên từ ble_suc_khoe_ota.ino, cộng các dòng nối ở 6.2
  man_hinh.h                  chép nguyên, KHÔNG sửa
  huyet_ap.ino                MỚI: toàn bộ code huyết áp (tab thứ hai của sketch)
```

Dùng tab `.ino` thứ hai, không dùng `.h`: Arduino ghép các file `.ino` thành một, nên `huyet_ap.ino` dùng được
biến toàn cục của file chính (`dichVu`, `tft`, `boVe`, `soMauDaLayEcg`, `ecgDangDo`…), không phải khai báo lại.

### 6.2 Các dòng sửa trong bản chép (danh sách đầy đủ, ngoài danh sách này không đổi gì)

Số dòng theo `ble_suc_khoe_ota.ino` hiện tại.

| # | Ở đâu | Thêm/sửa | Vì sao |
|---|---|---|---|
| 1 | dòng 109 `PHIEN_BAN_FW` | `"1.1"` → `"1.3"` | Biết đã nạp bản có huyết áp. Nhảy qua 1.2 vì đã có file `ota_v1.2` |
| 2 | sau dòng 735 `dtEcg.begin();` | `caiDatBleHuyetAp();` | Đặc tính mới phải nằm trong service riêng `4b3a0001`, đăng ký trước `dvNhipTim.begin()` |
| 3 | sau dòng 555 `xuLyMauPpg(...)` | `nhanMauPpgHuyetAp(irRaw & 0x3FFFF);` | Lấy từng mẫu IR kèm mốc thời gian |
| 4 | dòng 854, trước nhánh `else { s.loai = MH_CHINH; }` | nhánh mới `else if (dangHienHuyetAp()) { veManHuyetAp(); return; }` | Màn kết quả. Té ngã, cảnh báo, "đã báo" vẫn được ưu tiên hơn |
| 5 | sau dòng 1015 `capNhatEcg();` | `capNhatHuyetAp();` | Gửi gói PPG, hết 10 giây thì trả màn chính |
| D3-a | cạnh dòng 44 | `const bool CO_DEN_NEN = false;   // board v3: man khong co BLK, D3 la LO-` và `const uint8_t CHAN_ECG_TUOT_AM = D3;` | Board v3 |
| D3-b | dòng 787–788, 811, 871 | bọc `pinMode/digitalWrite(CHAN_TFT_BLK…)` trong `if (CO_DEN_NEN)` | Không xuất ra D3, tránh chống lại ngõ ra LO– của AD8232 |
| D3-c | dòng 590 `batDauEcg()` | thêm `pinMode(CHAN_ECG_TUOT_AM, INPUT);` | |
| D3-d | dòng 576 (trong ngắt ECG) | `if (digitalRead(CHAN_ECG_TUOT) \|\| digitalRead(CHAN_ECG_TUOT_AM)) v \|= 0x8000;` | Báo tuột điện cực theo cả LO+ và LO– |

Hệ quả của D3-b: trên v3, đèn nền màn luôn sáng. Khi "tắt", màn chỉ tắt hiển thị (DISPOFF và SLPIN) nên trông
đen nhưng vẫn tốn một ít điện. Điều này đã biết từ khi thiết kế v2 (mục N12, MINH chọn không sửa).

### 6.3 `huyet_ap.ino` làm gì

1. **Đặc tính mới** (`caiDatBleHuyetAp`):
   - `4b3a0006` PPG (Notify);
   - `4b3a0007` Kết quả huyết áp (Write, Write without response).
   - Định dạng ở mục 8.
2. **Gom mẫu PPG** (`nhanMauPpgHuyetAp`):
   - Chỉ gom khi `ecgDangDo` đúng và app đã bật notify ở `4b3a0006`.
   - Mỗi mẫu lưu IR 18 bit cùng **thời điểm đọc** (µs tính từ lúc bắt đầu đo ECG), lấy từ chính TIMER4 của ECG:
     - chụp bộ đếm bằng `TASKS_CAPTURE[1]`, cộng `soMauDaLayEcg × 4000`;
     - đọc trong lúc tắt ngắt rất ngắn. Nếu có sự kiện so khớp đang chờ thì cộng thêm 1 mẫu.
   - Vì vậy PPG và ECG dùng **cùng một đồng hồ đếm**, sai lệch giữa hai sóng chỉ phụ thuộc lúc firmware đọc FIFO.
   - Bộ đệm vòng 128 mẫu (khoảng 1,3 giây).
3. **Gửi** (`capNhatHuyetAp`, gọi trong `loop()`):
   - Gửi khi đã có ≥ 20 mẫu hoặc đã qua 250 ms. Tối đa 2 gói mỗi vòng.
   - BLE bận thì giữ lại để gửi vòng sau, giống cách ECG đang làm.
   - Bộ đệm đầy thì bỏ mẫu mới và đếm số mẫu mất. Số này gửi trong gói (mục 8) để app biết.
4. **Nhận kết quả** (callback ghi `4b3a0007`):
   - Chỉ ghi vào biến volatile, giống `khiNhanLenh`. Việc vẽ để `loop()` làm.
   - Nhận xong thì bật màn (`batManHinh()`) và hiện màn kết quả 10 giây.
5. **Màn kết quả** (vẽ bằng Adafruit GFX như `man_hinh.h`, font có sẵn, chữ không dấu):

```
  loai = 1 (ket qua)          loai = 2 (da hieu chuan)      loai = 0 (khong do duoc)
 ┌──────────────────┐        ┌──────────────────┐          ┌──────────────────┐
 │     HUYET AP     │        │   DA HIEU CHUAN  │          │  KHONG DO DUOC   │
 │                  │        │                  │          │                  │
 │     118/76       │        │     125/82       │          │     Do lai       │
 │      mmHg        │        │      mmHg        │          │ cham dien cuc    │
 │ Nhip 72  uoc luong│       │                  │          │   dung yen       │
 └──────────────────┘        └──────────────────┘          └──────────────────┘
```

   - Hết 10 giây, hoặc có té ngã hay cảnh báo, thì gọi `boVe.veLaiHet()` để màn chính vẽ lại toàn bộ.
   - Màn chính tự tắt sau 10 giây như cũ.

Không vẽ gì lên màn trong lúc đang đo. Ghi chú v3 có nói dây ECG_RA chạy cạnh LCD_SCK, vẽ màn lúc lấy mẫu sẽ gây nhiễu.

## 7. App

### 7.1 File

| File | Mới/sửa | Nội dung |
|---|---|---|
| `lib/huyet_ap.dart` | mới | Thuần Dart, không phụ thuộc Flutter, chạy được unit test. Gồm UUID mới, đọc gói PPG, tạo gói kết quả, toàn bộ thuật toán ở 7.2 |
| `lib/do_huyet_ap.dart` | mới | `DoHuyetAp extends ChangeNotifier`: dùng lại `DoEcg` sẵn có để đo 30 giây, gom gói PPG song song, xong thì tính, gửi kết quả xuống đồng hồ, lưu lịch sử. Chế độ: hiệu chuẩn hoặc đo |
| `lib/ho_so_huyet_ap.dart` | mới | Danh sách người đo (tên, hiệu chuẩn, 10 kết quả gần nhất) lưu bằng shared_preferences, khóa `huyet_ap_ho_so`. Không sửa `luu_tru.dart` |
| `lib/man_hinh_huyet_ap.dart` | mới | Giao diện ở 7.3 |
| `test/huyet_ap_test.dart` | mới | Mục 9 |
| `lib/dong_ho.dart` | sửa, khoảng 15 dòng thêm | Trong `_caiDatSauKhiKetNoi`: tìm `4b3a0006` (có thì nghe, gọi `khiCoGoiPpg`, bật notify) và `4b3a0007`. Thêm `bool get coHuyetAp`, `Future<void> guiKetQuaHuyetAp(List<int>)`. Khi mất kết nối thì xóa 2 đặc tính này. Firmware cũ không có 2 đặc tính thì app bỏ qua, như cách đang xử lý ECG |
| `lib/main.dart` | sửa, khoảng 10 dòng thêm | Tạo `doHuyetAp`, gán `dongHo.khiCoGoiPpg`, thêm nút "Huyết áp (ước lượng)" dưới nút ECG ở trang Số đo. Đo xong thì gọi `damMay.nhanHuyetAp(...)` |
| `lib/dam_may.dart` | sửa, khoảng 20 dòng thêm | Thêm hàm công khai `nhanHuyetAp(Map)` cùng hàng chờ gửi lại, làm giống hệt cách `nhanEcg` đang làm. Mất mạng thì giữ tối đa 20 kết quả. Phải thêm vào file này vì `_ghi` và `_thu` là hàm riêng của file. Không sửa dòng cũ nào, chỉ thêm 1 dòng gửi hàng chờ trong `nhanSoDo` |

Đo huyết áp đi qua `DoEcg`, nên mỗi lần đo cũng được lưu như một bản ghi ECG và tải lên Firebase như hiện nay.
Đây là quyết định của tôi: không phải sửa `do_ecg.dart`, và bản ghi ECG đó vẫn đúng là một lần đo ECG.

### 7.2 Thuật toán (trong `huyet_ap.dart`)

**a. Trục thời gian chung.** ECG mẫu thứ k (0, 1, 2…) được lấy ở lần so khớp thứ k + 1 của TIMER4, tức
t = (k + 1) × 4 ms. Đỉnh R lấy từ `phanTichEcg(mau).dinhR`. Có thể nội suy parabol để chính xác hơn 1 mẫu
(người làm quyết).

**b. Mốc thời gian PPG.** Mốc firmware gửi là lúc **đọc** mẫu, luôn trễ hơn lúc cảm biến lấy mẫu từ 0 đến khoảng 10 ms.
- Coi lúc lấy mẫu thật là τ_j = a + b·j.
- Tìm b bằng hồi quy tuyến tính trên chỉ số mẫu. Kiểm tra b nằm trong 9,5–10,5 ms.
- Lấy a theo **đường bao dưới**, tức phân vị thấp (khoảng 2 %) của (mốc − b·j).
- Trừ thêm độ trễ do MAX30102 lấy trung bình 4 mẫu ở 400 Hz, khoảng 3,75 ms. Hằng số này đặt tên riêng để dễ chỉnh.
- Nếu đường bao nhảy bậc (mất mẫu PPG vì vòng lặp kẹt quá 320 ms) thì chia đoạn và khớp từng đoạn với cùng b.
  Nhịp nào rơi vào chỗ nhảy thì bỏ.

**c. Chân sóng mạch.** IR thô giảm khi máu dồn tới, nên dùng x = −IR.
- Lọc trung bình trượt 5 mẫu (50 ms, cân giữa). Trừ nền trôi bằng trung bình trượt khoảng 1,5 giây.
- Với mỗi đỉnh R ở t_R: tìm điểm dốc lên nhất t_M của x trong cửa sổ [t_R + 80 ms, t_R + min(500 ms, 0,9 × RR)].
- Tìm điểm thấp nhất t_V của x giữa t_R và t_M.
- **Chân sóng** = giao của tiếp tuyến tại t_M với đường ngang qua x(t_V) (phương pháp tiếp tuyến cắt nhau,
  điểm Finnegan 2021 dùng):
  t_chân = t_M − (x(t_M) − x(t_V)) / x′(t_M).
- **PAT_k = t_chân − t_R.**

**d. Kiểm tra chất lượng.** Hỏng bất kỳ điều kiện nào thì trả "không đo được" kèm lý do. Không trả số.
- Bản ghi ECG không thiếu mẫu (`soMauThieu == 0`). Thiếu mẫu thì trục thời gian ECG bị co lại, PAT sai.
- Nhịp không nằm trong đoạn tuột điện cực. IR ≥ 50 000, cùng ngưỡng "đang đeo" của firmware.
- PAT_k trong 100–450 ms.
- Có ≥ 10 nhịp hợp lệ.
- PAT = trung vị. Độ phân tán (IQR) ≤ 20 % trung vị, nếu không thì báo "tín hiệu nhiễu".

**e. Hiệu chuẩn.** Lưu PAT0 = PAT của lần đo hiệu chuẩn, cùng SBP0/DBP0 nhập từ máy bắp tay.
- Ô nhập chỉ nhận tâm thu 80–200, tâm trương 40–130, và tâm thu − tâm trương ≥ 15.

**f. Đổi ra huyết áp: mô hình Poon và Zhang (2005)**, hiệu chuẩn một điểm. Với r = PAT0 / PAT:

```
DBP = SBP0/3 + 2·DBP0/3 + (2/γ)·ln(r) − (SBP0 − DBP0)/3 · r²
SBP = DBP + (SBP0 − DBP0) · r²
```

- γ = 0,031 mmHg⁻¹, theo bài so sánh của Finnegan et al. 2021 (Sci Rep 11:22767). **Phải đối chiếu lại** với
  bản PDF gốc của Poon 2005 khi viết báo cáo. Để γ là hằng số riêng.
- Kiểm tra nhanh: r = 1 thì ra đúng SBP0/DBP0. PAT ngắn lại thì cả hai tăng.
- Kết quả ngoài khoảng 80–200 / 40–130, hoặc chênh nhau < 15, thì báo "ngoài khoảng tin cậy, đo lại". Không hiện số.
- **Sai số kỳ vọng:** cùng bài Finnegan, mô hình Poon dùng PAT có RMSE khoảng 11 mmHg (tâm thu) và 8 mmHg
  (tâm trương). Nên ghi vào báo cáo và nói trước với hội đồng.

### 7.3 Giao diện

```
┌ Huyết áp (ước lượng) ─────────────────────────┐
│ Người đo: [ Thầy A            ▾ ]  [+ Người mới] │
│ Hiệu chuẩn: 14:05 · 125/82 mmHg · PAT0 238 ms   │
│                                                │
│ [ Hiệu chuẩn ]         [ Đo huyết áp ]          │
│                                                │
│ (đang đo)  Chạm ngón tay vào điện cực, ngồi yên │
│            ███████████░░░░░░  18/30 giây        │
│                                                │
│ (kết quả)        118 / 76 mmHg   · Nhịp 72      │
│            PAT 251 ms · 27 nhịp hợp lệ          │
│                                                │
│ 5 lần đo gần nhất của Thầy A …                  │
│ Ước lượng, không dùng để chẩn đoán.             │
└────────────────────────────────────────────────┘
```

- Chưa hiệu chuẩn thì nút "Đo huyết áp" bị mờ, có dòng "Cần hiệu chuẩn trước".
- Bấm "Hiệu chuẩn" mở hộp nhập Tâm thu / Tâm trương, có ghi "Đo máy bắp tay ngay trước, cùng tư thế ngồi".
  Bấm "Bắt đầu" thì đo 30 giây.
- Đo xong:
  - hiệu chuẩn hợp lệ thì gửi loại 2 xuống đồng hồ;
  - đo hợp lệ thì gửi loại 1;
  - hỏng thì gửi loại 0 và hiện lý do trên app.
- Đồng hồ chưa nạp firmware mới (`coHuyetAp` sai) thì báo "Hãy nạp firmware 1.3", giống cách màn ECG đang báo.

### 7.4 Firebase và web

**Dữ liệu mới:** `nguoiDung/{uid}/huyetAp/{luc}`. Chỉ tải kết quả hợp lệ và lần hiệu chuẩn, không tải lần đo hỏng.

```
huyetAp/{luc}  { luc, loai: "do" | "hieuChuan", tenNguoiDo, tamThu, tamTruong, nhip, patMs, soNhip,
                 hieuChuan: { luc, tamThu, tamTruong, patMs },   // hiệu chuẩn đã dùng để tính
                 ecgLuc }                                         // khóa của bản ghi ECG cùng lần đo
```

Khoảng 250 byte mỗi lần, cộng 20 KB sóng ECG đi theo đường ECG có sẵn. Hàm tạo JSON nằm trong `huyet_ap.dart`
và có unit test.

**Web** (`web/`):

| File | Mới/sửa | Nội dung |
|---|---|---|
| `src/HuyetAp.jsx` | mới | Khối "Huyết áp (ước lượng)": 20 lần gần nhất, mới ở trên |
| `src/huyetAp.js`, `src/huyetAp.test.js` | mới | Định dạng dòng hiển thị, test bằng vitest như `ecg.test.js` |
| `src/duLieu.js` | sửa, khoảng 10 dòng thêm | Thêm một lần nghe `huyetAp` (`orderByChild('luc')`, `limitToLast(20)`) và vài mục mẫu cho chế độ demo |
| `src/App.jsx` | sửa, 2–3 dòng thêm | Thêm `huyetAp: []` vào trạng thái, đặt `<KhoiHuyetAp>` dưới khối ECG |
| `src/styles.css` | thêm vài quy tắc | |
| `database.rules.json` | thêm 1 dòng | `"huyetAp": { ".indexOn": ["luc"] }` |
| `README.md` | thêm 1 dòng | Mô tả `huyetAp` trong mục "Dữ liệu trên Firebase" |

```
┌ Huyết áp (ước lượng) ──────────────────────────────────────┐
│ 14:32 28/11  Thầy A   118 / 76 mmHg   nhịp 72   PAT 251 ms   │
│ 14:28 28/11  Thầy A   Hiệu chuẩn 125 / 82 (máy bắp tay)      │
│ 14:10 28/11  Cô B     131 / 85 mmHg   nhịp 80   PAT 236 ms   │
│ Ước lượng từ thời gian truyền mạch (PAT), hiệu chuẩn bằng    │
│ máy bắp tay. Không dùng để chẩn đoán.                        │
└──────────────────────────────────────────────────────────────┘
```

**MINH phải làm bằng tay:**
- Dán lại `database.rules.json` vào Firebase Console, tab Rules, rồi bấm Publish. Chưa làm thì web vẫn chạy,
  chỉ tải chậm hơn và Firebase báo cảnh báo thiếu chỉ mục.
- Web và APK chỉ cập nhật khi code được gộp vào nhánh `main` (GitHub Actions `deploy-web.yml`, `build-app.yml`).

### 7.5 Dung lượng Firebase (gói Spark miễn phí)

Giới hạn của gói Spark cho Realtime Database: 1 GB lưu trữ, 10 GB tải xuống mỗi tháng, 100 kết nối cùng lúc.
Vượt giới hạn lưu trữ hoặc tải xuống thì Firebase **tắt database tới hết tháng**. Các con số tôi ước lượng:

| Dữ liệu | Mỗi lần | Ghi chú |
|---|---|---|
| Số đo 1 phút | 76 byte | 107 KB/ngày nếu đeo đủ 24 giờ |
| Một lần đo ECG | 19,9 KB | sóng 20 000 ký tự base64 |
| Một lần đo huyết áp | 20,2 KB | ECG cộng 250 byte tóm tắt |
| Cảnh báo | khoảng 190 byte | |

- **Tới ngày bảo vệ:** khoảng 10 MB, bằng 1 % của 1 GB. Giả định 30 ngày, đeo 12 giờ/ngày, 10 lần ECG/ngày,
  150 lần đo huyết áp, 5 cảnh báo/ngày.
- **Một năm đeo liên tục 24 giờ:** khoảng 217 MB, bằng 21 %. Phải gần 5 năm mới đầy.
- **Tải xuống:** chỗ tốn nhất là app ghi `hienTai` 10 giây/lần qua REST. Firebase trả lại dữ liệu vừa ghi,
  và phần trả lại đó tính vào hạn mức tải xuống. Ước lượng 0,2–1,3 GB/tháng tùy app có giữ kết nối HTTPS hay
  không. Vẫn dưới 10 GB.
- **Kết luận:** dự án này không có khả năng chạm giới hạn trong thời gian làm đồ án. Rủi ro thật là lỗi làm
  app ghi lặp liên tục. Trước buổi bảo vệ nên xem tab **Usage** của Realtime Database trong Firebase Console.

## 8. Giao thức BLE mới (sẽ thêm vào `docs/giao-thuc-ble.md`)

Cả hai đặc tính nằm trong service riêng `4b3a0001-…`. Số nhiều byte là little endian.

**`4b3a0006-8f6e-4c2a-9d1b-3e5f7a9c0b1d` PPG (Notify).** Chỉ gửi trong lúc đo ECG (lệnh `03`), khi app đã bật notify.

| Byte | Kiểu | Ý nghĩa |
|---|---|---|
| 0–1 | uint16 | số gói 0, 1, 2… trong một lần đo |
| 2 | uint8 | số mẫu PPG bị bỏ vì bộ đệm đầy, cộng dồn từ đầu lần đo (giới hạn ở 255) |
| 3 | uint8 | n = số mẫu trong gói |
| 4… | n × 7 byte | uint32 thời điểm đọc (µs từ lúc bắt đầu đo ECG, theo TIMER4) + uint24 IR (18 bit) |

MTU 247 thì n ≤ 34. MTU mặc định 23 thì n ≤ 2. App đã xin MTU 247 khi kết nối.

**`4b3a0007-8f6e-4c2a-9d1b-3e5f7a9c0b1d` Kết quả huyết áp (Write).** App ghi xuống để đồng hồ hiện.

| Byte | Kiểu | Ý nghĩa |
|---|---|---|
| 0 | uint8 | loại: 1 = kết quả đo, 2 = đã hiệu chuẩn, 0 = không đo được |
| 1 | uint8 | tâm thu, mmHg |
| 2 | uint8 | tâm trương, mmHg |
| 3 | uint8 | nhịp tim lần/phút, 0 = không có |

## 9. Kiểm thử

- **Unit test Dart** (`test/huyet_ap_test.dart`):
  - đọc gói PPG, kể cả gói sai độ dài;
  - khớp mốc thời gian với nhiễu 0–10 ms giả lập: ra a, b sai < 1 ms;
  - ECG và PPG giả với PAT biết trước (ví dụ 250 ms): thuật toán trả 250 ± 4 ms;
  - mô hình Poon: r = 1 ra đúng số hiệu chuẩn, PAT giảm thì huyết áp tăng;
  - các trường hợp phải báo "không đo được": ít nhịp, thiếu mẫu ECG, PAT ngoài khoảng, nhiễu.
- Toàn bộ test cũ của app vẫn chạy được (`flutter test`).
- **Web:** `npm test`, gồm test mới `huyetAp.test.js` và test cũ. `npm run build` chạy được. Mở chế độ demo
  (`?demo`) thì thấy khối Huyết áp.
- **Firebase:** test Dart cho JSON `huyetAp`. Thử thật bằng tài khoản gia đình: đo một lần rồi thấy dòng mới trên web.
- **Firmware:** biên dịch bằng arduino-cli cho `Seeeduino:nrf52:xiaonRF52840Sense`. So mã băm thư mục
  `ble_suc_khoe_ota/` trước và sau để chắc chắn không bị sửa.
- **Trên board v3** (MINH làm, tôi hướng dẫn):
  - nạp, xem Serial;
  - dùng nRF Connect xem 2 đặc tính mới;
  - đo ECG từ app và thấy gói PPG tới;
  - màn kết quả hiện rồi trả màn chính;
  - SOS, té ngã vẫn chạy trong lúc và sau khi đo;
  - tuột điện cực báo đúng theo cả LO+ và LO–.
- **Trên người:** MINH tự hiệu chuẩn, rồi đo 5 lần, có lần sau vận động nhẹ, mỗi lần đo kèm máy bắp tay.
  Ghi sai số vào chương 5.

## 10. Rủi ro và giới hạn (ghi vào báo cáo)

- PAT gồm cả thời gian tiền tống máu (PEP), thay đổi theo nhịp tim và gắng sức, nên sai số lớn hơn khi dùng PTT.
  Hiệu chuẩn một điểm chỉ bù được phần PEP lúc hiệu chuẩn.
- Mô hình dùng γ trung bình của quần thể, không đúng với mọi người. Hiệu chuẩn cũ thì lệch dần.
- Cổ tay cử động, tì không đều lên MAX30102, hay chạm điện cực không chắc đều làm hỏng phép đo. App sẽ báo đo lại.
- Gói PPG cộng gói ECG làm Bluetooth bận hơn. Nếu bộ đệm ECG đầy thì phép đo bị loại (7.2d).
  Đo thử phải xem `soMauMatEcg` trên Serial.

## 11. Quyết định của tôi (MINH xem lại)

1. Tên sketch mới `ble_suc_khoe_huyet_ap`. Firmware lên bản 1.3.
2. Dùng tab `huyet_ap.ino` thay vì `.h`.
3. Thêm 2 đặc tính mới, không thêm mã lệnh vào đặc tính Lệnh, để không phải sửa `khiNhanLenh`.
4. Đồng hồ hiện màn kết quả 10 giây, không thêm huyết áp vào màn chính.
5. Mô hình Poon và Zhang với γ = 0,031 mmHg⁻¹. Chân sóng theo phương pháp tiếp tuyến cắt nhau.
6. Đo huyết áp đi qua `DoEcg`, nên mỗi lần đo cũng là một bản ghi ECG.
7. Không có cảnh báo huyết áp. Lên Firebase chỉ tải con số và lần hiệu chuẩn, không tải sóng PPG và lần đo hỏng.
8. Làm trên nhánh git `claude/huyet-ap`. Chỉ commit khi MINH bảo.
9. Cập nhật thêm (không xóa gì) ở `docs/giao-thuc-ble.md`, `firmware/README.md` và `web/README.md`.
10. Web hiện huyết áp dạng danh sách 20 lần gần nhất, không vẽ biểu đồ.

## 12. Để người làm tự quyết

- Nội suy parabol cho đỉnh R và điểm dốc nhất.
- Kích thước chính xác của bộ đệm và ngưỡng gửi gói PPG, miễn RAM còn nhiều (hiện dùng 10 %).
- Bố cục pixel của màn kết quả trên đồng hồ, miễn giống phác thảo ở 6.3.
- Cách hiện lịch sử đo trong app.
