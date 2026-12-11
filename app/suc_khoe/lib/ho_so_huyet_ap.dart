// Ho so huyet ap tren dien thoai: moi nguoi do (vd. tung thay co trong hoi dong) co hieu chuan rieng
// va 10 ket qua gan nhat. Luu bang shared_preferences, khoa 'huyet_ap_ho_so' (khong dung chung luu_tru.dart).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'huyet_ap.dart';

class NguoiDoHa {
  final String ten;
  final HieuChuan? hieuChuan;
  final List<KetQuaDoHa> lichSu; // moi nhat truoc
  const NguoiDoHa(this.ten, this.hieuChuan, this.lichSu);

  Map<String, Object?> toJson() => {
        'ten': ten,
        'hieuChuan': hieuChuan?.toJson(),
        'lichSu': [for (final k in lichSu) k.toJson()],
      };

  factory NguoiDoHa.fromJson(Map<String, dynamic> j) => NguoiDoHa(
        j['ten'] as String? ?? '',
        j['hieuChuan'] == null ? null : HieuChuan.fromJson(j['hieuChuan'] as Map<String, dynamic>),
        [for (final k in (j['lichSu'] as List? ?? const [])) KetQuaDoHa.fromJson(k as Map<String, dynamic>)],
      );
}

class HoSoHuyetAp extends ChangeNotifier {
  static const khoa = 'huyet_ap_ho_so';
  static const soLichSuToiDa = 10;

  List<NguoiDoHa> ds = [];

  Future<void> tai() async {
    final p = await SharedPreferences.getInstance();
    try {
      ds = [
        for (final j in jsonDecode(p.getString(khoa) ?? '[]') as List) NguoiDoHa.fromJson(j as Map<String, dynamic>),
      ];
    } catch (_) {
      ds = []; // du lieu hong thi bo, khong lam app khong mo duoc
    }
    notifyListeners();
  }

  NguoiDoHa? tim(String ten) => ds.where((n) => n.ten == ten).firstOrNull;

  Future<void> themNguoi(String ten) async {
    final t = ten.trim();
    if (t.isEmpty || tim(t) != null) return;
    ds = [...ds, NguoiDoHa(t, null, const [])];
    await _luu();
  }

  /// Them ket qua vao lich su cua nguoi do. Lan hieu chuan thi thay hieu chuan cua nguoi do.
  Future<void> luuKetQua(KetQuaDoHa k) async {
    final cu = tim(k.tenNguoi) ?? NguoiDoHa(k.tenNguoi, null, const []);
    final moi = NguoiDoHa(
      cu.ten,
      k.laHieuChuan ? k.hieuChuan : cu.hieuChuan,
      [k, ...cu.lichSu].take(soLichSuToiDa).toList(),
    );
    ds = tim(k.tenNguoi) == null ? [...ds, moi] : [for (final n in ds) n.ten == k.tenNguoi ? moi : n];
    await _luu();
  }

  Future<void> _luu() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(khoa, jsonEncode([for (final n in ds) n.toJson()]));
    notifyListeners();
  }
}
