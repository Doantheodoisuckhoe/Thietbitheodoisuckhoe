// Dieu khien mot lan do huyet ap (hieu chuan hoac do): dung lai DoEcg de do ECG 30 giay, gom goi PPG
// cung luc, xong thi tinh PAT -> huyet ap, gui ket qua xuong dong ho, luu ho so va tai len Firebase.
// Tach khoi giao dien de chay unit test (test/do_huyet_ap_test.dart).
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'do_ecg.dart';
import 'ho_so_huyet_ap.dart';
import 'huyet_ap.dart';

enum TrangThaiHa { chuaDo, dangDo, xong, loi }

class DoHuyetAp extends ChangeNotifier {
  final DoEcg doEcg;
  final HoSoHuyetAp hoSo;
  final bool Function() coHuyetAp; // dong ho dang ket noi va co dac tinh PPG + ket qua (firmware 1.3)
  final Future<void> Function(List<int>) guiKetQua;
  final Future<void> Function(Map<String, Object?>) taiLen;

  DoHuyetAp({
    required this.doEcg,
    required this.hoSo,
    required this.coHuyetAp,
    required this.guiKetQua,
    required this.taiLen,
  }) {
    doEcg.addListener(_khiEcgDoi);
  }

  TrangThaiHa trangThai = TrangThaiHa.chuaDo;
  String? loi;
  KetQuaDoHa? ketQua;
  bool laHieuChuan = false; // lan do dang chay / vua xong la hieu chuan
  String? tenNguoi;

  int? _tamThu0, _tamTruong0;
  final List<MauPpg> _ppg = [];

  double get tienDo => doEcg.tienDo;
  int get soGiay => doEcg.soGiay;
  int get soMauPpg => _ppg.length;

  /// Hieu chuan: nguoi do vua do bang may bap tay duoc [tamThu]/[tamTruong].
  Future<void> hieuChuan(String ten, int tamThu, int tamTruong) async {
    final l = kiemTraNhapHieuChuan(tamThu, tamTruong);
    if (l != null) return _baoLoi(l, guiDongHo: false);
    await _batDau(ten, hieuChuan: true, tamThu: tamThu, tamTruong: tamTruong);
  }

  Future<void> doHuyetAp(String ten) async {
    if (hoSo.tim(ten)?.hieuChuan == null) {
      return _baoLoi('Cần hiệu chuẩn cho $ten bằng máy bắp tay trước khi đo.', guiDongHo: false);
    }
    await _batDau(ten, hieuChuan: false);
  }

  Future<void> _batDau(String ten, {required bool hieuChuan, int? tamThu, int? tamTruong}) async {
    if (trangThai == TrangThaiHa.dangDo) return;
    if (!coHuyetAp()) {
      return _baoLoi('Đồng hồ chưa kết nối, hoặc chưa có chức năng huyết áp. '
          'Hãy nạp firmware 1.3 (ble_suc_khoe_huyet_ap).', guiDongHo: false);
    }
    if (doEcg.trangThai == TrangThaiEcg.dangDo) {
      return _baoLoi('Đang đo điện tim ở màn khác. Đợi đo xong rồi thử lại.', guiDongHo: false);
    }
    _ppg.clear();
    loi = null;
    ketQua = null;
    laHieuChuan = hieuChuan;
    tenNguoi = ten;
    _tamThu0 = tamThu;
    _tamTruong0 = tamTruong;
    trangThai = TrangThaiHa.dangDo;
    notifyListeners();
    await doEcg.batDau(); // loi luc bat dau (chua ket noi...) di qua _khiEcgDoi
  }

  void nhanGoiPpg(GoiPpg g) {
    if (trangThai != TrangThaiHa.dangDo) return; // goi cua lan do ECG thuong: bo qua
    _ppg.addAll(g.mau);
  }

  Future<void> dung() async {
    if (trangThai != TrangThaiHa.dangDo) return;
    trangThai = TrangThaiHa.chuaDo;
    _ppg.clear();
    notifyListeners();
    await doEcg.dung();
  }

  void _khiEcgDoi() {
    if (trangThai != TrangThaiHa.dangDo) return;
    switch (doEcg.trangThai) {
      case TrangThaiEcg.loi:
        _baoLoi(doEcg.loi ?? 'Lỗi khi đo điện tim. Hãy đo lại.');
      case TrangThaiEcg.xong:
        _tinh();
      case TrangThaiEcg.dangDo:
        notifyListeners(); // tien do
      case TrangThaiEcg.chuaDo:
        break;
    }
  }

  void _tinh() {
    final e = doEcg.banGhi;
    final ten = tenNguoi;
    if (e == null || ten == null) return _baoLoi('Không có dữ liệu điện tim. Hãy đo lại.');
    final p = tinhPat(mauEcg: e.mau, soMauThieu: e.soMauThieu, coTuot: e.coTuotDienCuc, ppg: List.of(_ppg));
    final pat = p.patMs;
    if (p.loi != null || pat == null) return _baoLoi(p.loi ?? 'Không tính được PAT. Hãy đo lại.');

    final HieuChuan hc;
    final int tamThu, tamTruong;
    if (laHieuChuan) {
      hc = HieuChuan(e.luc, _tamThu0!, _tamTruong0!, pat);
      tamThu = hc.tamThu;
      tamTruong = hc.tamTruong;
    } else {
      final cu = hoSo.tim(ten)?.hieuChuan;
      if (cu == null) return _baoLoi('Cần hiệu chuẩn cho $ten trước khi đo.');
      final u = uocLuongHuyetAp(cu, pat);
      if (u == null) {
        return _baoLoi('Kết quả ngoài khoảng tin cậy (PAT ${pat.round()} ms, lúc hiệu chuẩn '
            '${cu.patMs.round()} ms). Hãy hiệu chuẩn lại rồi đo.');
      }
      hc = cu;
      tamThu = u.tamThu;
      tamTruong = u.tamTruong;
    }
    final k = KetQuaDoHa(
      luc: e.luc,
      tenNguoi: ten,
      laHieuChuan: laHieuChuan,
      tamThu: tamThu,
      tamTruong: tamTruong,
      nhip: p.nhip,
      patMs: pat,
      soNhip: p.soNhip,
      hieuChuan: hc,
      ecgLuc: e.luc.millisecondsSinceEpoch, // khoa ban ghi ECG tren Firebase (dam_may.dart)
    );
    ketQua = k;
    trangThai = TrangThaiHa.xong;
    notifyListeners();
    unawaited(_guiVaLuu(k));
  }

  Future<void> _guiVaLuu(KetQuaDoHa k) async {
    await guiKetQua(lenhKetQuaHuyetAp(
      k.laHieuChuan ? LoaiKetQuaHa.daHieuChuan : LoaiKetQuaHa.ketQua,
      tamThu: k.tamThu,
      tamTruong: k.tamTruong,
      nhip: k.nhip ?? 0,
    ));
    await hoSo.luuKetQua(k);
    await taiLen(huyetApJson(k));
  }

  void _baoLoi(String s, {bool guiDongHo = true}) {
    loi = s;
    trangThai = TrangThaiHa.loi;
    notifyListeners();
    // Dong ho hien "KHONG DO DUOC" de nguoi do biet ma do lai
    if (guiDongHo) unawaited(guiKetQua(lenhKetQuaHuyetAp(LoaiKetQuaHa.khongDoDuoc)));
  }

  @override
  void dispose() {
    doEcg.removeListener(_khiEcgDoi);
    super.dispose();
  }
}
