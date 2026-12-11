# Kế hoạch thực hiện: ước lượng huyết áp PAT

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Đo PAT (đỉnh R của ECG → chân sóng PPG) trong lần đo ECG 30 giây. App đổi PAT ra huyết áp theo hiệu chuẩn
từng người, rồi hiện trên app, trên đồng hồ và trên web.

**Architecture:** Firmware có sketch mới `ble_suc_khoe_huyet_ap`, gửi thêm mẫu IR kèm mốc µs lấy từ TIMER4 của ECG
qua đặc tính `4b3a0006`, và nhận kết quả qua `4b3a0007` để vẽ màn riêng. App (Dart) căn trục thời gian, tìm chân sóng,
tính PAT, dùng mô hình Poon–Zhang, lưu hồ sơ theo người, tải lên Firebase `huyetAp/{luc}`. Web thêm một khối danh sách.

**Tech Stack:**
- Arduino: gói Seeed nRF52 1.1.13, Bluefruit, Adafruit GFX.
- Flutter: flutter_blue_plus, shared_preferences, http (REST Firebase).
- React + Vite, Firebase JS SDK, `node --test`.

**Spec:** `docs/thiet-ke-huyet-ap-pat.md` (đã duyệt 28/11/2026).

## Global Constraints

- Không sửa gì trong `firmware/ble_suc_khoe_ota/` và `firmware/ble_suc_khoe/`. Mã băm gốc lưu ở scratchpad
  `ma_bam_firmware_cu.txt`.
- Chỉ sửa code cũ đúng các chỗ ở mục 6.2, 7.1, 7.4 của spec. Ở file cũ chỉ **thêm** dòng, ngoại trừ các dòng D3 và
  `PHIEN_BAN_FW`.
- Tên file, biến, hàm viết tiếng Việt không dấu. Chuỗi hiện trên đồng hồ viết không dấu. App và web có dấu.
- Hằng số:
  - γ = 0,031 mmHg⁻¹;
  - trễ MAX30102 3750 µs;
  - PAT hợp lệ 100–450 ms, cần ≥ 10 nhịp, IQR ≤ 20 % trung vị;
  - nhập hiệu chuẩn: tâm thu 80–200, tâm trương 40–130, chênh ≥ 15;
  - kết quả hợp lệ: tâm thu 80–200, tâm trương 40–130, chênh ≥ 15;
  - IR ≥ 50 000;
  - màn kết quả đồng hồ hiện 10 000 ms.
- Firmware bản `"1.3"`. UUID `4b3a0006-…` (PPG, Notify) và `4b3a0007-…` (kết quả, Write).
- Gói PPG: `soGoi u16, soMat u8, n u8, n × (u32 µs, u24 IR)`. Gói kết quả: `loai, tamThu, tamTruong, nhip` (4 × u8).
  Loại: 0 không đo được, 1 kết quả, 2 đã hiệu chuẩn.
- Không commit. Làm trên nhánh `claude/huyet-ap`.

## Review Focus

1. **App nối với firmware cũ** (không có `4b3a0006`/`4b3a0007`): màn huyết áp báo "Hãy nạp firmware 1.3", không đo,
   không lỗi. Test trong Task 4.
2. **Mất kết nối giữa lần đo:** `DoEcg` báo lỗi thì `DoHuyetAp` cũng báo lỗi. Không gửi gì xuống đồng hồ, không tải
   gì lên Firebase. Test trong Task 4.
3. **Nhập hiệu chuẩn sai** (để trống, tâm thu ≤ tâm trương, ngoài khoảng): hiện lý do, không bắt đầu đo. Test trong Task 3.
4. **Gói PPG tới khi không đo huyết áp** (đang ở màn ECG thường): bỏ qua, không lẫn vào lần đo sau. Test trong Task 4.
5. **Có tuột điện cực trong lần đo:** trả "không đo được". Spec nói bỏ từng nhịp tuột, nhưng `BanGhiEcg` chỉ có cờ
   cho cả lần đo, nên làm chặt hơn spec: loại cả lần đo. Test trong Task 3.

---

### Task 1: Sketch mới và phần sửa D3 cho board v3

**Files:**
- Create: `firmware/ble_suc_khoe_huyet_ap/ble_suc_khoe_huyet_ap.ino` (chép `ble_suc_khoe_ota.ino`)
- Create: `firmware/ble_suc_khoe_huyet_ap/man_hinh.h` (chép nguyên)

- [ ] **Bước 1:** Biên dịch bản gốc để biết môi trường chạy được:
  `arduino-cli compile --fqbn Seeeduino:nrf52:xiaonRF52840Sense firmware/ble_suc_khoe_ota --build-path <scratchpad>/build_ota`.
  Kết quả mong đợi: `Sketch uses … bytes`. Build để ngoài thư mục gốc để không đụng tới nó.
- [ ] **Bước 2:** Chép 2 file. Sửa theo mục 6.2 của spec: dòng 1 (`PHIEN_BAN_FW "1.3"`), D3-a đến D3-d.
  Thêm 1 dòng ghi chú đầu file: sketch này dành cho board v3 và có huyết áp.
- [ ] **Bước 3:** Biên dịch sketch mới. Kết quả mong đợi: thành công, không có cảnh báo mới so với bản gốc.

### Task 2: `huyet_ap.ino` (BLE PPG, kết quả, màn đồng hồ) và các dòng nối

**Files:**
- Create: `firmware/ble_suc_khoe_huyet_ap/huyet_ap.ino`
- Modify: `ble_suc_khoe_huyet_ap.ino`, đúng 4 dòng nối số 2–5 của mục 6.2 spec

**Interfaces:**
- Produces (main `.ino` gọi):
  - `void caiDatBleHuyetAp()`
  - `void nhanMauPpgHuyetAp(uint32_t ir)`
  - `void capNhatHuyetAp()`
  - `bool dangHienHuyetAp()`
  - `void veManHuyetAp()`
- Consumes: biến toàn cục `dichVu`, `tft`, `boVe`, `ecgDangDo`, `soMauDaLayEcg`, `CO_DEN_NEN`, `CHAN_TFT_BLK`, các hàm
  `batManHinh()`, `UUID_RIENG(x)`.

- [ ] **Bước 1:** Viết `uint32_t thoiDiemEcgUs()`:

```cpp
// Thoi diem tinh tu luc bat dau do ECG, cung dong ho voi mau ECG (TIMER4 1 MHz, xoa moi 4000 us).
__disable_irq();
NRF_TIMER4->TASKS_CAPTURE[1] = 1;
uint32_t us = NRF_TIMER4->CC[1];
uint32_t n = soMauDaLayEcg;
bool cho = NRF_TIMER4->EVENTS_COMPARE[0];   // da so khop nhung ngat chua chay
__enable_irq();
if (cho && us < 2000) n++;
return n * 4000UL + us;
```

- [ ] **Bước 2:** Viết các hàm còn lại theo mục 6.3 của spec:
  - Bộ đệm vòng 128 mẫu `{uint32 us, uint32 ir}`, đếm mẫu mất (giới hạn 255).
  - Gom mẫu khi `ecgDangDo && dtPpg.notifyEnabled()`.
  - Gửi khi ≥ 20 mẫu hoặc đã 250 ms, tối đa 2 gói mỗi vòng. Mỗi gói tối đa `(MTU − 3 − 4) / 7` mẫu, không quá 34.
  - Đặt lại số gói, số mất và bộ đệm khi một lần đo ECG mới bắt đầu (`ecgDangDo` chuyển từ sai sang đúng).
  - Callback ghi `4b3a0007` (độ dài ≥ 4) chỉ chép vào biến volatile. `capNhatHuyetAp()` thấy có kết quả mới thì
    `batManHinh()` và đặt hạn hiện 10 000 ms. Hết hạn thì `boVe.veLaiHet()`.
  - Màn vẽ 3 dạng giống phác thảo 6.3 của spec. Dùng `FreeSansBold24pt7b` cho số và `FreeSans9pt7b` cho chữ.
    Bật đèn nền chỉ khi `CO_DEN_NEN`. Chỉ vẽ lại khi nội dung đổi.
- [ ] **Bước 3:** Thêm 4 dòng nối, đúng vị trí ở mục 6.2 spec. Hàm `huyet_ap.ino` chạy sau phần màn cũ: dòng nối số 4
  đặt sau nhánh `MH_DA_BAO` và trước `MH_CHINH`.
- [ ] **Bước 4:** Biên dịch. Kết quả mong đợi: thành công. RAM tăng < 2 KB so với Task 1.

### Task 3: `huyet_ap.dart`, thuật toán và giao thức (TDD)

**Files:**
- Create: `app/suc_khoe/lib/huyet_ap.dart`
- Test: `app/suc_khoe/test/huyet_ap_test.dart`

**Interfaces (Produces):**

```dart
const uuidPpg = '4b3a0006-8f6e-4c2a-9d1b-3e5f7a9c0b1d';
const uuidKetQuaHuyetAp = '4b3a0007-8f6e-4c2a-9d1b-3e5f7a9c0b1d';
const gammaPoon = 0.031, treMax30102Us = 3750;
class MauPpg { final int thoiDiemUs; final int ir; }
class GoiPpg { final int soGoi; final int soMat; final List<MauPpg> mau; static GoiPpg? tuByte(List<int> b); }
enum LoaiKetQuaHa { khongDoDuoc(0), ketQua(1), daHieuChuan(2); final int ma; }
List<int> lenhKetQuaHuyetAp(LoaiKetQuaHa loai, {int tamThu = 0, int tamTruong = 0, int nhip = 0});
String? kiemTraNhapHieuChuan(int? tamThu, int? tamTruong);           // null = hop le
List<double>? thoiDiemThatPpg(List<int> thoiDiemDocUs);              // us, da tru tre; null = khong khop duoc
class KetQuaPat { final double? patMs; final int soNhip; final double? iqrMs; final int? nhip; final String? loi; }
KetQuaPat tinhPat({required List<int> mauEcg, required int soMauThieu, required bool coTuot, required List<MauPpg> ppg});
class HieuChuan { final DateTime luc; final int tamThu, tamTruong; final double patMs; toJson(); fromJson(); }
({int tamThu, int tamTruong})? uocLuongHuyetAp(HieuChuan hc, double patMs);  // null = ngoai khoang tin cay
class KetQuaDoHa { luc, tenNguoi, laHieuChuan, tamThu, tamTruong, nhip, patMs, soNhip, HieuChuan hieuChuan, ecgLuc; toJson(); fromJson(); }
Map<String, Object?> huyetApJson(KetQuaDoHa k);   // dung cau truc muc 7.4 spec
```

- [ ] **Bước 1:** Viết test (thất bại vì chưa có file):
  - `GoiPpg.tuByte`:
    - gói 2 mẫu `[5,0, 3, 2, (1000000 LE u32), (0x01,0x86,0x01), …]` → `soGoi 5`, `soMat 3`, `ir 0x018601`;
    - sai độ dài → `null`.
  - `lenhKetQuaHuyetAp(ketQua, tamThu:118, tamTruong:76, nhip:72)` → `[1,118,76,72]`. Giá trị > 255 bị chặn ở 255.
  - `kiemTraNhapHieuChuan`: `(120,80)` → `null`. Các trường hợp sau đều khác `null`: `(null,80)`, `(80,80)`, `(210,80)`,
    `(120,35)`, `(100,90)`.
  - `thoiDiemThatPpg`: 3000 mẫu, τ_j = 7000 + 10 020·j. Mốc đọc = τ_j + 3750 + nhiễu đều 0–9 000 µs, có lúc gom
    5 mẫu đọc cùng mốc. Kết quả lệch τ_j < 1 000 µs. Bước mẫu 12 000 µs → `null`.
  - `tinhPat` với ECG và PPG giả (nhịp 72, PAT thật 250 ms):
    - ECG mẫu k ở thời điểm (k + 1) × 4 ms;
    - PPG: x = −IR, tăng tuyến tính 100 ms từ chân rồi giảm theo hàm mũ τ = 300 ms;
    - IR nền 100 000, biên 2 000;
    - kết quả `patMs` = 250 ± 4, `soNhip ≥ 30`.
  - `tinhPat` trả `loi != null` khi:
    - `soMauThieu > 0`;
    - `coTuot`;
    - IR < 50 000;
    - chỉ 8 giây dữ liệu (< 10 nhịp);
    - PPG nhiễu ngẫu nhiên.
  - `uocLuongHuyetAp`:
    - hiệu chuẩn 120/80, PAT0 250: PAT 250 → (120, 80), PAT 225 → (133, 84) ± 1;
    - PAT 125 → `null` (ngoài khoảng).
  - `huyetApJson` có đủ các khóa: `luc, loai ('do'|'hieuChuan'), tenNguoiDo, tamThu, tamTruong, nhip, patMs, soNhip,
    hieuChuan{luc,tamThu,tamTruong,patMs}, ecgLuc`. `KetQuaDoHa` đi qua `toJson` rồi `fromJson` không đổi.
- [ ] **Bước 2:** `flutter test test/huyet_ap_test.dart` → FAIL (không tìm thấy file hoặc hàm).
- [ ] **Bước 3:** Viết `huyet_ap.dart` theo mục 7.2 spec.
  - Đỉnh R: dùng `phanTichEcg(mauEcg)` có sẵn.
  - `nhip` lấy từ `nhipTb`.
  - Chặn `thoiDiemThatPpg`:
    - b = hệ số góc hồi quy, a = phân vị 2 % của (mốc − b·j);
    - chỗ phần dư nhảy bậc > 15 ms thì chia đoạn;
    - b ngoài 9 500–10 500 → `null`.
- [ ] **Bước 4:** `flutter test test/huyet_ap_test.dart` → PASS. `flutter analyze` → không có vấn đề mới.

### Task 4: Đo, hồ sơ, BLE, Firebase trong app

**Files:**
- Create: `lib/ho_so_huyet_ap.dart`, `lib/do_huyet_ap.dart`
- Modify (chỉ thêm): `lib/dong_ho.dart`, `lib/dam_may.dart`
- Test: `test/do_huyet_ap_test.dart`

**Interfaces:**
- Consumes: Task 3, và `DoEcg` (`batDau`, `dung`, `trangThai`, `banGhi`, `loi`, `addListener`).
- Produces:

```dart
class NguoiDoHa { final String ten; final HieuChuan? hieuChuan; final List<KetQuaDoHa> lichSu; }  // lichSu toi da 10, moi truoc
class HoSoHuyetAp extends ChangeNotifier {   // shared_preferences khoa 'huyet_ap_ho_so'
  List<NguoiDoHa> ds; Future<void> tai(); Future<void> themNguoi(String ten);
  NguoiDoHa? tim(String ten); Future<void> luuKetQua(KetQuaDoHa k); }   // k.laHieuChuan -> cap nhat hieuChuan
enum TrangThaiHa { chuaDo, dangDo, xong, loi }
class DoHuyetAp extends ChangeNotifier {
  DoHuyetAp({required DoEcg doEcg, required HoSoHuyetAp hoSo, required bool Function() coHuyetAp,
             required Future<void> Function(List<int>) guiKetQua, required Future<void> Function(Map<String, Object?>) taiLen});
  TrangThaiHa trangThai; String? loi; KetQuaDoHa? ketQua; double get tienDo;
  Future<void> hieuChuan(String ten, int tamThu, int tamTruong); Future<void> doHuyetAp(String ten);
  void nhanGoiPpg(GoiPpg g); Future<void> dung(); }
// DongHo them: void Function(GoiPpg)? khiCoGoiPpg; bool get coHuyetAp; Future<void> guiKetQuaHuyetAp(List<int> goi);
// DamMay them: Future<void> nhanHuyetAp(Map<String, Object?> j);   // PUT huyetAp/{luc}, hang cho toi da 20
```

- [ ] **Bước 1:** Viết test `do_huyet_ap_test.dart`, dùng `DoEcg` thật với `guiLenh` giả, `SharedPreferences.setMockInitialValues({})`:
  - `coHuyetAp == false` → `loi` chứa "firmware 1.3", trạng thái `loi`, không gửi lệnh nào.
  - Hiệu chuẩn rồi cho gói ECG và PPG giả (bộ sinh của Task 3) chạy hết:
    - `hoSo.tim('A').hieuChuan.tamThu == 120`;
    - đã gửi `[2,120,80,nhip]`;
    - `taiLen` nhận `loai 'hieuChuan'`.
  - Đo khi chưa hiệu chuẩn → `loi`, không gửi lệnh ECG.
  - Gọi `doEcg.matKetNoi()` giữa chừng → `trangThai loi`, gửi `[0,0,0,0]`, `taiLen` không được gọi.
  - Gói PPG tới khi `trangThai != dangDo` → bỏ qua. Lần đo sau bắt đầu với danh sách PPG rỗng.
  - `HoSoHuyetAp`: lưu rồi `tai()` lại vẫn còn. `lichSu` giữ tối đa 10 mục.
- [ ] **Bước 2:** `flutter test test/do_huyet_ap_test.dart` → FAIL.
- [ ] **Bước 3:** Viết `ho_so_huyet_ap.dart` và `do_huyet_ap.dart`.
  - `DoHuyetAp` nghe `doEcg`, và chỉ phản ứng khi chính nó đang `dangDo`.
  - Đo xong: gọi `tinhPat` → hiệu chuẩn hoặc `uocLuongHuyetAp` → `guiKetQua` → `hoSo.luuKetQua` → `taiLen`.
  - Hỏng ở bất kỳ bước nào thì gửi loại 0 và đặt `loi` bằng tiếng Việt có dấu.
- [ ] **Bước 4:** Thêm vào `dong_ho.dart`:
  - sau khối ECG trong `_caiDatSauKhiKetNoi`: tìm 2 đặc tính, có `4b3a0006` thì nghe và bật notify;
  - khi mất kết nối: đặt `null`;
  - thêm getter và hàm gửi kết quả.
- [ ] **Bước 5:** Thêm vào `dam_may.dart`:
  - `nhanHuyetAp` và `_guiHuyetApCho`, giống `nhanEcg` / `_guiEcgCho`;
  - 1 dòng `if (_haCho.isNotEmpty) viec.add(_guiHuyetApCho);` trong `nhanSoDo`.
- [ ] **Bước 6:** `flutter test` (toàn bộ, kể cả test cũ) → PASS. `flutter analyze` → không có vấn đề mới.

### Task 5: Màn hình app và nối vào `main.dart`

**Files:**
- Create: `lib/man_hinh_huyet_ap.dart` (`ManHinhHuyetAp({doHuyetAp, hoSo, dongHo})`)
- Modify (chỉ thêm): `lib/main.dart`
  - tạo `hoSoHa` và `doHuyetAp` (`taiLen: damMay.nhanHuyetAp`, `guiKetQua: dongHo.guiKetQuaHuyetAp`);
  - `await hoSoHa.tai()` trong `main()`;
  - `dongHo.khiCoGoiPpg = doHuyetAp.nhanGoiPpg;`;
  - nút `FilledButton.tonalIcon` "Đo huyết áp (ước lượng)" (`Icons.bloodtype`) ngay dưới nút ECG.

- [ ] **Bước 1:** Viết màn hình theo phác thảo 7.3 spec:
  - danh sách người, nút "Người mới";
  - hộp nhập hiệu chuẩn dùng `kiemTraNhapHieuChuan`;
  - thanh tiến độ, kết quả, lịch sử, dòng "Ước lượng, không dùng để chẩn đoán";
  - rời màn khi đang đo thì gọi `doHuyetAp.dung()`.
- [ ] **Bước 2:** Viết widget test `test/man_hinh_huyet_ap_test.dart`:
  - chưa có người → nút "Đo huyết áp" bị mờ;
  - hộp hiệu chuẩn nhập `100/90` → hiện lỗi.
- [ ] **Bước 3:** `flutter test` → PASS. `flutter analyze` → không có vấn đề mới.
- [ ] **Bước 4:** `flutter build apk --debug` → build được. Nếu máy thiếu Android SDK thì ghi lại và bỏ qua,
  vì CI `build-app.yml` sẽ build.

### Task 6: Web

**Files:**
- Create: `web/src/huyetAp.js`, `web/src/huyetAp.test.js`, `web/src/HuyetAp.jsx`
- Modify (chỉ thêm): `web/src/duLieu.js`, `web/src/App.jsx`, `web/src/styles.css`, `web/database.rules.json`, `web/README.md`

**Interfaces:**
- `export function dongHuyetAp(x)`:
  - đo → `{ ten, chinh: '118 / 76 mmHg', phu: 'nhịp 72 · PAT 251 ms' }`;
  - hiệu chuẩn → `{ ten, chinh: 'Hiệu chuẩn 125 / 82', phu: 'máy bắp tay' }`.
- `export function KhoiHuyetAp({ ds, bayGio })`.
- `theoDoiDuLieu` trả thêm `huyetAp` (20 mục mới nhất, mới trước).

- [ ] **Bước 1:** Viết test `huyetAp.test.js` cho cả hai dạng của `dongHuyetAp`, và trường hợp thiếu `nhip` → `phu` không có "nhịp".
- [ ] **Bước 2:** `npm test` → FAIL.
- [ ] **Bước 3:** Viết `huyetAp.js` và `HuyetAp.jsx`:
  - kiểu dòng giống `dong-thoi-gian`, dùng `ngayGio`;
  - khi trống: "Chưa có lần đo huyết áp nào…";
  - ghi chú: "Ước lượng từ thời gian truyền mạch (PAT), hiệu chuẩn bằng máy bắp tay. Không dùng để chẩn đoán."
- [ ] **Bước 4:** Thêm vào các file cũ:
  - `duLieu.js`: 1 lần nghe `huyetAp`, `huyetAp: []` trong trạng thái, 3 mục mẫu trong `taoDemo`;
  - `App.jsx`: `huyetAp: []` trong state ban đầu, `<KhoiHuyetAp>` sau `<KhoiEcg>`;
  - `database.rules.json`: dòng chỉ mục;
  - `README.md`: 1 dòng trong khối cấu trúc dữ liệu.
- [ ] **Bước 5:** `npm ci && npm test && npm run build` → PASS và build xong.

### Task 7: Tài liệu và kiểm tra toàn bộ

- [ ] **Bước 1:** Thêm mục "Huyết áp (từ 28/11/2026)" vào `docs/giao-thuc-ble.md` theo mục 8 spec.
  Thêm 1 dòng `ble_suc_khoe_huyet_ap/` vào bảng trong `firmware/README.md`.
- [ ] **Bước 2:** Chạy `sha256sum -c ma_bam_firmware_cu.txt` → toàn bộ `OK`.
- [ ] **Bước 3:** Chạy lại:
  - biên dịch firmware;
  - `flutter test`, `flutter analyze`;
  - `npm test`, `npm run build`.
  Ghi số Flash/RAM.
- [ ] **Bước 4:** `git status`, `git diff --stat`. Danh sách file khớp với danh sách file của các task, không có file lạ.
