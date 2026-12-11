// Bo sinh tin hieu gia dung chung cho test huyet ap (huyet_ap_test.dart, do_huyet_ap_test.dart).
import 'dart:math' as math;

import 'package:suc_khoe/giao_thuc.dart';
import 'package:suc_khoe/huyet_ap.dart';

// ---------- Bo sinh tin hieu gia ----------
// Truc thoi gian giong firmware: mau ECG thu k lay o (k + 1) x 4 ms ke tu luc bat dau do (TIMER4).
const nhipGia = 72;
const chuKyGia = 60 / nhipGia; // giay
const phaR = 0.28; // dinh R nam o pha 0,28 giay cua moi nhip

List<double> thoiDiemRGia(int giay) => [
      for (var m = 0; m * chuKyGia + phaR < giay; m++) m * chuKyGia + phaR,
    ];

/// ECG gia P-QRS-T + troi nen + nhieu nho (giong test/ecg_test.dart), mau k o t = (k + 1) / 250.
List<int> taoEcgGia({int giay = 30}) {
  final r = math.Random(1);
  double g(double ph, double tam, double rong) => math.exp(-math.pow((ph - tam) / rong, 2));
  return [
    for (var k = 0; k < giay * tanSoEcg; k++)
      () {
        final t = (k + 1) / tanSoEcg, ph = t % chuKyGia;
        var v = 0.12 * g(ph, 0.15, 0.03) - 0.1 * g(ph, 0.26, 0.008) + g(ph, phaR, 0.01) -
            0.25 * g(ph, 0.30, 0.01) + 0.3 * g(ph, 0.5, 0.05);
        v += 0.4 * math.sin(2 * math.pi * 0.3 * t) + (r.nextDouble() - 0.5) * 0.05;
        return (1900 + 300 * v).round();
      }(),
  ];
}

/// Mot nhip song mach (the tich mau): tang tuyen tinh 100 ms tu chan, roi giam theo ham mu tau 300 ms.
double nhipMach(double u) => u < 0 ? 0 : (u < 0.1 ? u / 0.1 : math.exp(-(u - 0.1) / 0.3));

/// Mau PPG gia giong firmware gui len: thoi diem DOC mau (us) va IR.
/// Thoi diem lay mau that tau_j = 7000 + buocUs * j. Moc doc = tau_j + 3750 (tre MAX30102) + tre doc 0-9 ms;
/// khoang 1/20 lan doc gom 5 mau cung luc (vong loop cham). [boTu, boSo]: bo mat mot doan mau (FIFO tran).
List<MauPpg> taoPpgGia({
  int giay = 30,
  double patMs = 250,
  int irNen = 100000,
  int bienDo = 2000,
  int buocUs = 10020,
  bool nhieu = false,
  int? boTu,
  int boSo = 0,
}) {
  final r = math.Random(2);
  final chan = [for (final t in thoiDiemRGia(giay)) t + patMs / 1000];
  final tau = <double>[for (var j = 0; 7000 + buocUs * j < giay * 1e6; j++) 7000.0 + buocUs * j];
  int ir(int j) {
    if (nhieu) return irNen + r.nextInt(2 * bienDo) - bienDo;
    final t = tau[j] / 1e6;
    var x = 0.0;
    for (final c in chan) {
      x += nhipMach(t - c);
    }
    return (irNen - bienDo * x + r.nextInt(7) - 3).round();
  }

  final doc = List<double>.filled(tau.length, 0);
  var j = 0;
  while (j < tau.length) {
    final gom = (r.nextInt(20) == 0 && j + 5 <= tau.length) ? 5 : 1;
    final luc = tau[j + gom - 1] + 3750 + r.nextDouble() * 9000;
    for (var k = 0; k < gom; k++) {
      doc[j + k] = luc;
    }
    j += gom;
  }
  return [
    for (var i = 0; i < tau.length; i++)
      if (boTu == null || i < boTu || i >= boTu + boSo) MauPpg(doc[i].round(), ir(i)),
  ];
}

List<int> leByte(int v, int n) => [for (var i = 0; i < n; i++) (v >> (8 * i)) & 0xFF];
