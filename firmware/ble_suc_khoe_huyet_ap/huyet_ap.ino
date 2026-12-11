// Uoc luong huyet ap bang PAT (thiet ke: docs/thiet-ke-huyet-ap-pat.md, giao thuc: docs/giao-thuc-ble.md).
// Dong ho KHONG tu tinh huyet ap. Trong luc do ECG 30 giay (lenh 03), dong ho gui them mau hong ngoai (IR) cua
// MAX30102 kem thoi diem doc mau (us, cung dong ho TIMER4 voi mau ECG) qua dac tinh PPG 4b3a0006. App tim dinh R
// va chan song mach, tinh PAT, doi ra huyet ap roi ghi ket qua xuong dac tinh 4b3a0007 de dong ho hien 10 giay.
//
// File chinh chi goi 5 ham o day: caiDatBleHuyetAp(), nhanMauPpgHuyetAp(), capNhatHuyetAp(),
// dangHienHuyetAp(), veManHuyetAp().

const uint8_t UUID_PPG[16]       = UUID_RIENG(0x06);
const uint8_t UUID_KET_QUA_HA[16] = UUID_RIENG(0x07);
BLECharacteristic dtPpg(UUID_PPG);
BLECharacteristic dtKetQuaHa(UUID_KET_QUA_HA);

const uint8_t  PPG_MAU_MOI_GOI_TOI_DA = 34;   // 4 + 34 x 7 = 242 byte, vua MTU 247
const uint8_t  PPG_GUI_KHI_DU_MAU     = 20;
const uint32_t PPG_GUI_SAU_MS         = 250;
const uint32_t HIEN_HUYET_AP_MS       = 10000;

// Bo dem vong mau PPG (chi gom trong luc do ECG)
const uint16_t KICH_THUOC_DEM_PPG = 128;   // ~1,3 giay o 100 mau/giay
struct MauPpgHa { uint32_t us; uint32_t ir; };
MauPpgHa demPpg[KICH_THUOC_DEM_PPG];
uint16_t dauPpg = 0, soPpgTrongDem = 0;    // dauPpg = vi tri mau cu nhat
uint16_t soGoiPpg = 0;
uint8_t  soMatPpg = 0;                     // mau bi bo vi bo dem day, cong don trong 1 lan do (toi da 255)
uint32_t soPpgDaGui = 0;
uint32_t lanGuiPpg = 0;
bool     ecgTruocHa = false;

// Ket qua app ghi xuong (callback BLE chi chep vao day, loop() moi xu ly)
volatile uint8_t ketQuaHaMoi[4];
volatile bool    coKetQuaHaMoi = false;
uint8_t  ketQuaHa[4] = {0, 0, 0, 0};       // loai, tam thu, tam truong, nhip
bool     haDangHien = false;
uint32_t haHetLuc = 0;
bool     daVeManHa = false;
uint32_t lanVeManHaCuoi = 0;

// ------------------------------------------------------------
// Thoi diem tinh tu luc bat dau do ECG (us), cung dong ho voi mau ECG: TIMER4 1 MHz, xoa moi 4000 us,
// moi lan so khop ngat ECG tang soMauDaLayEcg. Mau ECG thu k (0, 1, 2...) lay o thoi diem (k + 1) x 4000 us.
uint32_t thoiDiemEcgUs() {
  __disable_irq();
  NRF_TIMER4->TASKS_CAPTURE[1] = 1;
  uint32_t us = NRF_TIMER4->CC[1];
  uint32_t n = soMauDaLayEcg;
  bool cho = NRF_TIMER4->EVENTS_COMPARE[0];   // da so khop nhung ngat chua kip chay
  __enable_irq();
  if (cho && us < 2000) n++;
  return n * 4000UL + us;
}

void khiNhanKetQuaHa(uint16_t, BLECharacteristic*, uint8_t* duLieu, uint16_t doDai) {
  if (doDai < 4) return;
  for (uint8_t i = 0; i < 4; i++) ketQuaHaMoi[i] = duLieu[i];
  coKetQuaHaMoi = true;
}

// Goi trong caiDatBle(), ngay sau dtEcg.begin(): 2 dac tinh nam trong service rieng 4b3a0001.
void caiDatBleHuyetAp() {
  dtPpg.setProperties(CHR_PROPS_NOTIFY);
  dtPpg.setPermission(SECMODE_OPEN, SECMODE_NO_ACCESS);
  dtPpg.setMaxLen(4 + 7 * PPG_MAU_MOI_GOI_TOI_DA);
  dtPpg.begin();

  dtKetQuaHa.setProperties(CHR_PROPS_WRITE | CHR_PROPS_WRITE_WO_RESP);
  dtKetQuaHa.setPermission(SECMODE_NO_ACCESS, SECMODE_OPEN);
  dtKetQuaHa.setMaxLen(4);
  dtKetQuaHa.setWriteCallback(khiNhanKetQuaHa);
  dtKetQuaHa.begin();
}

// Lan do ECG moi bat dau: xoa bo dem, dem lai so goi.
void kiemTraLanDoMoiHa() {
  if (ecgDangDo && !ecgTruocHa) {
    dauPpg = soPpgTrongDem = 0;
    soGoiPpg = 0;
    soMatPpg = 0;
    soPpgDaGui = 0;
    lanGuiPpg = millis();
  }
  if (!ecgDangDo && ecgTruocHa) {
    Serial.print("# PPG huyet ap: da xep gui "); Serial.print(soPpgDaGui);
    Serial.print(" mau, mat "); Serial.println(soMatPpg);
  }
  ecgTruocHa = ecgDangDo;
}

// Goi cho tung mau trong docFifoPpg(), ngay sau xuLyMauPpg().
void nhanMauPpgHuyetAp(uint32_t ir) {
  kiemTraLanDoMoiHa();
  if (!ecgDangDo || !dtPpg.notifyEnabled()) return;
  uint32_t us = thoiDiemEcgUs();
  if (soPpgTrongDem >= KICH_THUOC_DEM_PPG) {   // Bluetooth gui khong kip: bo mau moi, app biet qua so mat
    if (soMatPpg < 255) soMatPpg++;
    return;
  }
  demPpg[(dauPpg + soPpgTrongDem) % KICH_THUOC_DEM_PPG] = { us, ir };
  soPpgTrongDem++;
}

// Goi: so goi u16, so mat u8, n u8, n x (u32 us, u24 IR). Tra ve false neu BLE ban.
bool guiGoiPpg(uint8_t n) {
  uint8_t goi[4 + 7 * PPG_MAU_MOI_GOI_TOI_DA];
  goi[0] = soGoiPpg & 0xFF; goi[1] = soGoiPpg >> 8; goi[2] = soMatPpg; goi[3] = n;
  for (uint8_t i = 0; i < n; i++) {
    const MauPpgHa& m = demPpg[(dauPpg + i) % KICH_THUOC_DEM_PPG];
    uint8_t* p = goi + 4 + 7 * i;
    p[0] = m.us & 0xFF; p[1] = (m.us >> 8) & 0xFF; p[2] = (m.us >> 16) & 0xFF; p[3] = m.us >> 24;
    p[4] = m.ir & 0xFF; p[5] = (m.ir >> 8) & 0xFF; p[6] = (m.ir >> 16) & 0xFF;
  }
  if (!dtPpg.notify(goi, 4 + 7 * n)) return false;
  dauPpg = (dauPpg + n) % KICH_THUOC_DEM_PPG;
  soPpgTrongDem -= n;
  soGoiPpg++;
  soPpgDaGui += n;
  return true;
}

void guiPpgHuyetAp() {
  if (soPpgTrongDem == 0) return;
  if (!Bluefruit.connected() || !dtPpg.notifyEnabled()) { soPpgTrongDem = 0; return; }
  // Con dang do thi gom du mau hoac du thoi gian moi gui; do xong thi gui het phan con lai.
  if (ecgDangDo && soPpgTrongDem < PPG_GUI_KHI_DU_MAU && millis() - lanGuiPpg < PPG_GUI_SAU_MS) return;
  BLEConnection* kn = Bluefruit.Connection(Bluefruit.connHandle());
  uint16_t mtu = kn ? kn->getMtu() : 23;
  uint8_t toiDa = (mtu > 3 + 4 + 7) ? (uint8_t)min((mtu - 3 - 4) / 7, (int)PPG_MAU_MOI_GOI_TOI_DA) : 1;
  for (uint8_t lan = 0; lan < 2 && soPpgTrongDem > 0; lan++) {   // toi da 2 goi moi vong loop
    uint8_t n = soPpgTrongDem < toiDa ? soPpgTrongDem : toiDa;
    if (!guiGoiPpg(n)) break;                                     // BLE ban: vong sau gui tiep
    lanGuiPpg = millis();
  }
}

// Goi trong loop(), ngay sau capNhatEcg().
void capNhatHuyetAp() {
  kiemTraLanDoMoiHa();
  guiPpgHuyetAp();

  if (coKetQuaHaMoi) {
    coKetQuaHaMoi = false;
    for (uint8_t i = 0; i < 4; i++) ketQuaHa[i] = ketQuaHaMoi[i];
    haDangHien = true;
    haHetLuc = millis() + HIEN_HUYET_AP_MS;
    daVeManHa = false;
    Serial.print("# Ket qua huyet ap tu app: loai "); Serial.print(ketQuaHa[0]);
    Serial.print(", "); Serial.print(ketQuaHa[1]); Serial.print('/'); Serial.print(ketQuaHa[2]);
    Serial.print(" mmHg, nhip "); Serial.println(ketQuaHa[3]);
    batManHinh();
  }
  if (haDangHien && (int32_t)(millis() - haHetLuc) >= 0) {
    haDangHien = false;
    boVe.veLaiHet();   // man chinh ve lai toan bo
  }
}

bool dangHienHuyetAp() {
  return CO_MAN_HINH && haDangHien;
}

// ------------------------------------------------------------
// Man ket qua (240 x 240, chu khong dau vi font Adafruit GFX chi co ASCII)
void chuGiuaHa(const char* s, int16_t y, const GFXfont* f, uint16_t mau) {
  int16_t x1, y1; uint16_t w, h;
  tft.setFont(f); tft.setTextSize(1); tft.setTextColor(mau);
  tft.getTextBounds(s, 0, y, &x1, &y1, &w, &h);
  tft.setCursor(120 - (int16_t)(w / 2) - x1, y);
  tft.print(s);
}

void veManHuyetAp() {
  batManHinh();   // giu man sang; tu tat theo man chinh sau khi het 10 giay
  // Lan ve truoc da lau (man khac nhu canh bao vua ve de len, hoac man vua bat lai) thi ve lai.
  if (millis() - lanVeManHaCuoi > 500) daVeManHa = false;
  lanVeManHaCuoi = millis();
  if (daVeManHa) return;
  daVeManHa = true;

  char so[12];
  snprintf(so, sizeof so, "%u/%u", ketQuaHa[1], ketQuaHa[2]);
  tft.fillScreen(MH_DEN);
  if (ketQuaHa[0] == 1) {
    chuGiuaHa("HUYET AP", 72, &FreeSansBold12pt7b, MH_DO_TIM);
    chuGiuaHa(so, 134, &FreeSansBold24pt7b, MH_TRANG);
    chuGiuaHa("mmHg", 162, &FreeSans9pt7b, MH_XAM);
    char dong[28];
    if (ketQuaHa[3]) snprintf(dong, sizeof dong, "Nhip %u - uoc luong", ketQuaHa[3]);
    else strcpy(dong, "uoc luong");
    chuGiuaHa(dong, 194, &FreeSans9pt7b, MH_XAM);
  } else if (ketQuaHa[0] == 2) {
    chuGiuaHa("DA HIEU CHUAN", 78, &FreeSansBold12pt7b, MH_XANH_LA);
    chuGiuaHa(so, 140, &FreeSansBold24pt7b, MH_TRANG);
    chuGiuaHa("mmHg", 168, &FreeSans9pt7b, MH_XAM);
  } else {
    chuGiuaHa("KHONG DO DUOC", 88, &FreeSansBold12pt7b, MH_CAM);
    chuGiuaHa("Do lai:", 128, &FreeSans9pt7b, MH_TRANG);
    chuGiuaHa("cham dien cuc", 152, &FreeSans9pt7b, MH_TRANG);
    chuGiuaHa("ngoi yen", 176, &FreeSans9pt7b, MH_TRANG);
  }
  if (CO_DEN_NEN) digitalWrite(CHAN_TFT_BLK, HIGH);
}
