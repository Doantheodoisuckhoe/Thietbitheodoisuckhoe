// Uoc luong huyet ap bang PAT (pulse arrival time): thoi gian tu dinh R cua ECG toi chan song mach PPG o co tay.
// Thiet ke: docs/thiet-ke-huyet-ap-pat.md (muc 7.2). Giao thuc BLE: docs/giao-thuc-ble.md (muc Huyet ap).
// File nay khong phu thuoc Flutter de chay unit test (test/huyet_ap_test.dart).
//
// Chi la UOC LUONG cho nguyen mau nghien cuu, khong dung de chan doan.
import 'dart:math' as math;

import 'ecg.dart';
import 'giao_thuc.dart';

const uuidPpg = '4b3a0006-8f6e-4c2a-9d1b-3e5f7a9c0b1d';
const uuidKetQuaHuyetAp = '4b3a0007-8f6e-4c2a-9d1b-3e5f7a9c0b1d';

/// He so gamma (mmHg^-1) cua mo hinh Poon-Zhang 2005, lay theo Finnegan et al. 2021 (Sci Rep 11:22767).
/// Can doi chieu voi bai goc truoc khi dua vao bao cao.
const gammaPoon = 0.031;

/// MAX30102 lay trung binh 4 mau o 400 Hz: moi mau ra tre khoang 3,75 ms so voi tam cua so lay mau.
const treMax30102Us = 3750;
const tanSoPpgDanhNghia = 100;
const nguongIrDangDeo = 50000; // giong NGUONG_CO_TAY cua firmware
const patToiThieuMs = 100.0, patToiDaMs = 450.0;
const soNhipToiThieu = 10;
const iqrToiDa = 0.2; // do phan tan PAT cho phep, so voi trung vi

// ---------------- Goi BLE ----------------

/// Mot mau PPG dong ho gui len: thoi diem DOC mau (us tu luc bat dau do ECG) va IR (18 bit).
class MauPpg {
  final int thoiDiemUs;
  final int ir;
  const MauPpg(this.thoiDiemUs, this.ir);
}

/// Goi PPG: so goi u16, so mau mat u8, n u8, n x (u32 thoi diem, u24 IR), little-endian.
class GoiPpg {
  final int soGoi;
  final int soMat; // mau bi bo tren dong ho vi bo dem day, cong don trong lan do
  final List<MauPpg> mau;
  const GoiPpg(this.soGoi, this.soMat, this.mau);

  static GoiPpg? tuByte(List<int> b) {
    if (b.length < 4) return null;
    final n = b[3];
    if (b.length != 4 + 7 * n) return null;
    return GoiPpg(b[0] | (b[1] << 8), b[2], [
      for (var i = 0; i < n; i++)
        MauPpg(
          b[4 + 7 * i] | (b[5 + 7 * i] << 8) | (b[6 + 7 * i] << 16) | (b[7 + 7 * i] << 24),
          b[8 + 7 * i] | (b[9 + 7 * i] << 8) | (b[10 + 7 * i] << 16),
        ),
    ]);
  }
}

enum LoaiKetQuaHa {
  khongDoDuoc(0),
  ketQua(1),
  daHieuChuan(2);

  final int ma;
  const LoaiKetQuaHa(this.ma);
}

int _byte(int v) => v < 0 ? 0 : (v > 255 ? 255 : v);

/// Goi 4 byte ghi xuong dac tinh Ket qua huyet ap: loai, tam thu, tam truong, nhip.
List<int> lenhKetQuaHuyetAp(LoaiKetQuaHa loai, {int tamThu = 0, int tamTruong = 0, int nhip = 0}) =>
    [loai.ma, _byte(tamThu), _byte(tamTruong), _byte(nhip)];

/// Kiem tra so nhap tu may bap tay. Tra ve null neu hop le, nguoc lai la ly do (hien cho nguoi dung).
String? kiemTraNhapHieuChuan(int? tamThu, int? tamTruong) {
  if (tamThu == null || tamTruong == null) return 'Nhập đủ tâm thu và tâm trương đo bằng máy bắp tay.';
  if (tamThu < 80 || tamThu > 200) return 'Tâm thu phải trong khoảng 80–200 mmHg.';
  if (tamTruong < 40 || tamTruong > 130) return 'Tâm trương phải trong khoảng 40–130 mmHg.';
  if (tamThu - tamTruong < 15) return 'Tâm thu phải lớn hơn tâm trương ít nhất 15 mmHg.';
  return null;
}

// ---------------- Can thoi gian PPG ----------------

double _trungVi(List<double> a) {
  final b = [...a]..sort();
  return b[b.length ~/ 2];
}

double _phanVi(List<double> a, double p) {
  final b = [...a]..sort();
  return b[(p * (b.length - 1)).floor()];
}

/// Thoi diem lay mau that (us, cung truc voi ECG) cua tung mau PPG, tu thoi diem DOC mau ma dong ho gui.
///
/// Thoi diem doc luon tre hon luc cam bien lay mau tu 0 den ~10 ms (va hon nua khi vong lap cham), nen
/// coi luc lay mau that la a + b*j roi khop theo DUONG BAO DUOI:
/// - b (us/mau): trung vi do doc giua cac diem som nhat cua tung cua so 50 mau, cach nhau 5-15 cua so.
///   Khong lay moi cap: neu co doan mat mau, qua nua so cap cat qua doan mat se lam lech trung vi.
/// - Doan mat mau (FIFO tran) lam phan du nhay bac > 15 ms: chia doan, moi doan co a rieng
///   (phan vi 2 % cua phan du). Mau o vung giap ranh khong biet thuoc doan nao: tra ve NaN.
/// Tra null neu qua it mau hoac buoc mau khong nam trong 9,5-10,5 ms.
List<double>? thoiDiemThatPpg(List<int> thoiDiemDocUs) {
  const cuaSo = 50, buocDanhNghia = 10000.0, nhayBac = 15000.0;
  final doc = thoiDiemDocUs;
  final n = doc.length;
  if (n < 4 * cuaSo) return null;

  // Diem som nhat (so voi buoc danh nghia) trong moi cua so
  final ji = <int>[];
  for (var a = 0; a < n; a += cuaSo) {
    final b = math.min(a + cuaSo, n);
    var tot = a;
    for (var j = a + 1; j < b; j++) {
      if (doc[j] - buocDanhNghia * j < doc[tot] - buocDanhNghia * tot) tot = j;
    }
    ji.add(tot);
  }
  final doDoc = <double>[
    for (var p = 0; p < ji.length; p++)
      for (var q = p + 5; q < ji.length && q <= p + 15; q++) (doc[ji[q]] - doc[ji[p]]) / (ji[q] - ji[p]),
  ];
  if (doDoc.isEmpty) return null;
  final b = _trungVi(doDoc);
  if (b < 9500 || b > 10500) return null;

  // Chia doan o cho phan du som nhat nhay bac
  double du(int j) => doc[j] - b * j;
  final kq = List<double>.filled(n, double.nan);
  var batDau = 0;
  void khopDoan(int tu, int den) {
    if (den <= tu) return;
    final a = _phanVi([for (var j = tu; j < den; j++) du(j)], 0.02);
    for (var j = tu; j < den; j++) {
      kq[j] = a + b * j - treMax30102Us;
    }
  }

  for (var w = 1; w < ji.length; w++) {
    if (du(ji[w]) - du(ji[w - 1]) > nhayBac) {
      khopDoan(batDau, ji[w - 1] + 1); // mau tu ji[w-1]+1 den ji[w]-1: vung giap ranh, de NaN
      batDau = ji[w];
    }
  }
  khopDoan(batDau, n);
  return kq;
}

// ---------------- PAT ----------------

class KetQuaPat {
  final double? patMs; // trung vi PAT, null neu khong do duoc
  final int soNhip; // so nhip hop le
  final double? iqrMs;
  final int? nhip; // lan/phut tu ECG
  final String? loi; // ly do khong do duoc (tieng Viet, hien cho nguoi dung)
  const KetQuaPat({this.patMs, this.soNhip = 0, this.iqrMs, this.nhip, this.loi});
}

/// Tinh PAT tu mot lan do ECG 30 giay va cac mau PPG gom duoc cung luc.
/// Mau ECG thu k lay o (k + 1) x 4 ms ke tu luc bat dau do (cung truc voi thoi diem PPG).
KetQuaPat tinhPat({
  required List<int> mauEcg,
  required int soMauThieu,
  required bool coTuot,
  required List<MauPpg> ppg,
}) {
  // Thieu mau ECG thi truc thoi gian ECG bi co lai, PAT sai: bo ca lan do.
  if (soMauThieu > 0) return const KetQuaPat(loi: 'Mất một phần sóng điện tim trong lúc đo. Hãy đo lại.');
  // Ban ghi ECG chi co co tuot dien cuc cho ca lan do: co tuot la bo ca lan do.
  if (coTuot) return const KetQuaPat(loi: 'Có lúc tuột điện cực. Hãy chạm chắc điện cực, ngồi yên và đo lại.');
  if (ppg.length < 10 * tanSoPpgDanhNghia) {
    return const KetQuaPat(loi: 'Không nhận đủ sóng mạch từ đồng hồ. Hãy đo lại.');
  }
  if (_trungVi([for (final m in ppg) m.ir.toDouble()]) < nguongIrDangDeo) {
    return const KetQuaPat(loi: 'Cảm biến chưa áp sát cổ tay. Đeo chặt đồng hồ rồi đo lại.');
  }
  final t = thoiDiemThatPpg([for (final m in ppg) m.thoiDiemUs]);
  if (t == null) return const KetQuaPat(loi: 'Không căn được thời gian sóng mạch. Hãy đo lại.');

  // Dinh R, noi suy parabol de chinh xac hon 1 mau (4 ms)
  final ecg = phanTichEcg(mauEcg);
  final y = ecg.daLoc;
  double thoiDiemR(int k) {
    var lech = 0.0;
    if (k > 0 && k < y.length - 1) {
      final a = y[k - 1].abs(), b = y[k].abs(), c = y[k + 1].abs();
      final m = a - 2 * b + c;
      if (m != 0) lech = (0.5 * (a - c) / m).clamp(-0.5, 0.5);
    }
    return (k + 1 + lech) * 1e6 / tanSoEcg;
  }

  final tR = [for (final k in ecg.dinhR) thoiDiemR(k)];
  if (tR.length < 2) return const KetQuaPat(loi: 'Không thấy nhịp tim trên sóng điện tim. Hãy đo lại.');
  final rrTv = _trungVi([for (var i = 0; i + 1 < tR.length; i++) tR[i + 1] - tR[i]]);

  // Song mach: x = -IR (mau don toi thi IR giam), loc trung binh 50 ms, tru nen troi 1,5 giay
  final xs = trungBinhTruot([for (final m in ppg) -m.ir.toDouble()], 5);
  final nen = trungBinhTruot(xs, 151);
  final v = [for (var j = 0; j < xs.length; j++) xs[j] - nen[j]];
  final d = List<double>.filled(v.length, double.nan); // dao ham theo thoi gian that, don vi / us
  for (var j = 1; j + 1 < v.length; j++) {
    final dt = t[j + 1] - t[j - 1];
    if (dt > 0) d[j] = (v[j + 1] - v[j - 1]) / dt;
  }

  final pat = <double>[];
  var j0 = 0;
  for (var i = 0; i < tR.length; i++) {
    final r = tR[i];
    final khoang = i + 1 < tR.length ? tR[i + 1] - r : rrTv;
    final tu = r + 80000, den = r + math.min(500000.0, 0.9 * khoang);
    while (j0 < t.length && !(t[j0] >= r)) {
      j0++; // mau dau tien sau dinh R (NaN coi nhu chua toi)
    }
    if (j0 >= t.length) break;
    // Trong [R, den] khong duoc co mau NaN (vung mat mau)
    var jCuoi = j0, hong = false;
    while (jCuoi < t.length && (t[jCuoi].isNaN || t[jCuoi] <= den)) {
      if (t[jCuoi].isNaN) hong = true;
      jCuoi++;
    }
    if (hong || jCuoi >= t.length) continue;
    // Diem doc len nhanh nhat trong cua so
    var jM = -1;
    for (var j = j0; j < jCuoi; j++) {
      if (t[j] >= tu && !d[j].isNaN && (jM < 0 || d[j] > d[jM])) jM = j;
    }
    if (jM < 0 || d[jM] <= 0 || ppg[jM].ir < nguongIrDangDeo) continue;
    // Day song giua R va diem doc nhat; chan song = giao cua tiep tuyen tai jM voi duong ngang qua day
    var jV = j0;
    for (var j = j0; j <= jM; j++) {
      if (v[j] < v[jV]) jV = j;
    }
    final chan = t[jM] - (v[jM] - v[jV]) / d[jM];
    final ms = (chan - r) / 1000;
    if (ms >= patToiThieuMs && ms <= patToiDaMs) pat.add(ms);
  }

  if (pat.length < soNhipToiThieu) {
    return KetQuaPat(
      soNhip: pat.length,
      nhip: ecg.nhipTb,
      loi: 'Chỉ bắt được ${pat.length} nhịp hợp lệ (cần ít nhất $soNhipToiThieu). '
          'Hãy ngồi yên, chạm chắc điện cực và đo lại.',
    );
  }
  final tv = _trungVi(pat);
  final iqr = _phanVi(pat, 0.75) - _phanVi(pat, 0.25);
  if (iqr > iqrToiDa * tv) {
    return KetQuaPat(
      soNhip: pat.length,
      iqrMs: iqr,
      nhip: ecg.nhipTb,
      loi: 'Sóng mạch nhiễu (PAT dao động ${iqr.round()} ms). Hãy ngồi yên và đo lại.',
    );
  }
  return KetQuaPat(patMs: tv, soNhip: pat.length, iqrMs: iqr, nhip: ecg.nhipTb);
}

// ---------------- Hieu chuan va mo hinh Poon-Zhang ----------------

/// Hieu chuan mot diem cho mot nguoi: so may bap tay va PAT do ngay sau do.
class HieuChuan {
  final DateTime luc;
  final int tamThu, tamTruong;
  final double patMs;
  const HieuChuan(this.luc, this.tamThu, this.tamTruong, this.patMs);

  Map<String, Object> toJson() =>
      {'luc': luc.millisecondsSinceEpoch, 'tamThu': tamThu, 'tamTruong': tamTruong, 'patMs': patMs};

  factory HieuChuan.fromJson(Map<String, dynamic> j) => HieuChuan(
        DateTime.fromMillisecondsSinceEpoch((j['luc'] as num).toInt()),
        (j['tamThu'] as num).toInt(),
        (j['tamTruong'] as num).toInt(),
        (j['patMs'] as num).toDouble(),
      );
}

/// Poon va Zhang (2005), hieu chuan mot diem, r = PAT0 / PAT:
///   DBP = SBP0/3 + 2*DBP0/3 + (2/gamma)*ln(r) - (SBP0 - DBP0)/3 * r^2
///   SBP = DBP + (SBP0 - DBP0) * r^2
/// Tra null neu ket qua ngoai khoang tin cay (tam thu 80-200, tam truong 40-130, chenh >= 15).
({int tamThu, int tamTruong})? uocLuongHuyetAp(HieuChuan hc, double patMs) {
  if (patMs <= 0 || hc.patMs <= 0) return null;
  final r = hc.patMs / patMs, r2 = r * r;
  final s0 = hc.tamThu.toDouble(), d0 = hc.tamTruong.toDouble();
  final dbp = s0 / 3 + 2 * d0 / 3 + (2 / gammaPoon) * math.log(r) - (s0 - d0) / 3 * r2;
  final sbp = dbp + (s0 - d0) * r2;
  final tt = sbp.round(), tr = dbp.round();
  if (tt < 80 || tt > 200 || tr < 40 || tr > 130 || tt - tr < 15) return null;
  return (tamThu: tt, tamTruong: tr);
}

// ---------------- Ket qua mot lan do ----------------

class KetQuaDoHa {
  final DateTime luc;
  final String tenNguoi;
  final bool laHieuChuan;
  final int tamThu, tamTruong;
  final int? nhip;
  final double patMs;
  final int soNhip;
  final HieuChuan hieuChuan; // hieu chuan da dung (lan hieu chuan: chinh no)
  final int ecgLuc; // khoa ban ghi ECG cung lan do tren Firebase (ecg/{luc})

  const KetQuaDoHa({
    required this.luc,
    required this.tenNguoi,
    required this.laHieuChuan,
    required this.tamThu,
    required this.tamTruong,
    required this.nhip,
    required this.patMs,
    required this.soNhip,
    required this.hieuChuan,
    required this.ecgLuc,
  });

  Map<String, Object?> toJson() => {
        'luc': luc.millisecondsSinceEpoch,
        'tenNguoi': tenNguoi,
        'laHieuChuan': laHieuChuan,
        'tamThu': tamThu,
        'tamTruong': tamTruong,
        'nhip': nhip,
        'patMs': patMs,
        'soNhip': soNhip,
        'hieuChuan': hieuChuan.toJson(),
        'ecgLuc': ecgLuc,
      };

  factory KetQuaDoHa.fromJson(Map<String, dynamic> j) => KetQuaDoHa(
        luc: DateTime.fromMillisecondsSinceEpoch((j['luc'] as num).toInt()),
        tenNguoi: j['tenNguoi'] as String? ?? '',
        laHieuChuan: j['laHieuChuan'] as bool? ?? false,
        tamThu: (j['tamThu'] as num).toInt(),
        tamTruong: (j['tamTruong'] as num).toInt(),
        nhip: (j['nhip'] as num?)?.toInt(),
        patMs: (j['patMs'] as num).toDouble(),
        soNhip: (j['soNhip'] as num?)?.toInt() ?? 0,
        hieuChuan: HieuChuan.fromJson(j['hieuChuan'] as Map<String, dynamic>),
        ecgLuc: (j['ecgLuc'] as num).toInt(),
      );
}

double _motSoLe(double x) => (x * 10).round() / 10;

/// Du lieu tai len Firebase: /nguoiDung/{uid}/huyetAp/{luc} (cau truc o muc 7.4 cua thiet ke).
Map<String, Object?> huyetApJson(KetQuaDoHa k) => {
      'luc': k.luc.millisecondsSinceEpoch,
      'loai': k.laHieuChuan ? 'hieuChuan' : 'do',
      'tenNguoiDo': k.tenNguoi,
      'tamThu': k.tamThu,
      'tamTruong': k.tamTruong,
      'nhip': k.nhip,
      'patMs': _motSoLe(k.patMs),
      'soNhip': k.soNhip,
      'hieuChuan': {
        'luc': k.hieuChuan.luc.millisecondsSinceEpoch,
        'tamThu': k.hieuChuan.tamThu,
        'tamTruong': k.hieuChuan.tamTruong,
        'patMs': _motSoLe(k.hieuChuan.patMs),
      },
      'ecgLuc': k.ecgLuc,
    };
