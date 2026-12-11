// Firmware THU OTA toi gian (17/11/2026) - chi de thu nap firmware qua BLE (OTA) bang dien thoai.
//   - KHONG watchdog, KHONG cam bien, KHONG man hinh, KHONG che do an toan, KHONG nut SOS.
//     (Mach cu dang loi I2C: ban day du bi treo luc khoi tao cam bien -> watchdog reset -> OTA de bi cat.)
//   - BLE ten "DoAn-SucKhoe", dich vu DFU (BLEDfu) dang ky DAU TIEN.
//   - Device Information: Firmware Revision = PHIEN_BAN_FW ("T1" khi nap USB, "T2" la goi OTA de thu).
//   - USB Serial 115200: in phien ban moi 2 giay; go "dfu" + Enter -> vao bootloader cho OTA (ten AdaDFU).
// Board: "Seeed XIAO nRF52840 Sense" (goi Seeed nRF52 Boards, KHONG phai ban mbed).

#include <Adafruit_TinyUSB.h>
#include <bluefruit.h>

#ifndef PHIEN_BAN_FW_DEF
#define PHIEN_BAN_FW_DEF "T1"
#endif
const char* PHIEN_BAN_FW = PHIEN_BAN_FW_DEF;
const char* TEN_THIET_BI = "DoAn-SucKhoe";

BLEDfu bledfu;      // phai begin() truoc moi service khac
BLEDis thongTin;

void setup() {
  Serial.begin(115200);
  while (!Serial && millis() < 3000) {}

  Bluefruit.begin();
  Bluefruit.setName(TEN_THIET_BI);
  Bluefruit.setTxPower(4);
  bledfu.begin();

  thongTin.setManufacturer("Do an tot nghiep");
  thongTin.setModel("Thu OTA");
  thongTin.setFirmwareRev(PHIEN_BAN_FW);
  thongTin.begin();

  Bluefruit.Periph.setConnectCallback([](uint16_t) { Serial.println("# Dien thoai da ket noi"); });
  Bluefruit.Periph.setDisconnectCallback([](uint16_t, uint8_t lyDo) {
    Serial.print("# Mat ket noi, ly do 0x"); Serial.println(lyDo, HEX);
  });

  Bluefruit.Advertising.addFlags(BLE_GAP_ADV_FLAGS_LE_ONLY_GENERAL_DISC_MODE);
  Bluefruit.Advertising.addName();   // ten nam ngay trong goi quang ba chinh (dien thoai hien dung ten)
  Bluefruit.Advertising.restartOnDisconnect(true);
  Bluefruit.Advertising.setInterval(32, 244);
  Bluefruit.Advertising.setFastTimeout(30);
  Bluefruit.Advertising.start(0);

  Serial.print("# Firmware thu OTA "); Serial.print(PHIEN_BAN_FW);
  Serial.println(" - BLE DoAn-SucKhoe, co dich vu DFU, khong watchdog");
}

void loop() {
  static uint32_t lanIn = 0;
  if (millis() - lanIn >= 2000) {
    lanIn = millis();
    Serial.print("# Dang chay firmware "); Serial.print(PHIEN_BAN_FW);
    Serial.println(Bluefruit.connected() ? " [da ket noi]" : "");
  }
  static char lenh[8]; static uint8_t n = 0;
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      lenh[n] = 0;
      if (n == 3 && strncmp(lenh, "dfu", 3) == 0) {
        Serial.println("# Vao bootloader cho OTA (ten AdaDFU)");
        Serial.flush(); delay(100);
        enterOTADfu();
      }
      n = 0;
    } else if (n < sizeof(lenh) - 1) {
      lenh[n++] = c;
    }
  }
  delay(10);
}
