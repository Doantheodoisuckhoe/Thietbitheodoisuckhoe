#include <Adafruit_TinyUSB.h>

const uint8_t  CHAN_ECG  = A0;    // AD8232 OUTPUT
const uint8_t  CHAN_TUOT = D1;    // AD8232 LO+ (hoac diem gop LO+/LO-)
const uint32_t CHU_KY_US = 4000;  // 250 mau/giay
const uint8_t  SO_MAU_TB = 10;    // trung binh 40 ms, triet nhieu 50 Hz

uint32_t lanDocToi;
uint32_t tong = 0;
uint8_t  dem = 0, demTuot = 0;

void setup() {
  Serial.begin(115200);
  while (!Serial && millis() < 3000) {}
  analogReadResolution(12);
  pinMode(CHAN_TUOT, INPUT);
  lanDocToi = micros();
}

void loop() {
  if ((int32_t)(micros() - lanDocToi) < 0) return;
  lanDocToi += CHU_KY_US;
  tong += analogRead(CHAN_ECG);
  if (digitalRead(CHAN_TUOT)) demTuot++;
  if (++dem < SO_MAU_TB) return;

  uint16_t trungBinh = tong / SO_MAU_TB;
  bool tuot = demTuot > SO_MAU_TB / 2;
  tong = 0; dem = 0; demTuot = 0;

  Serial.print("ECG:");
  Serial.println(tuot ? 0 : trungBinh);   // tuot dien cuc thi rot ve 0
}