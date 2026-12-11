import 'package:flutter_test/flutter_test.dart';
import 'package:suc_khoe/huyet_ap.dart';

import 'tin_hieu_gia.dart';

void main() {
  group('Goi PPG', () {
    test('doc goi 2 mau', () {
      final b = [5, 0, 3, 2, ...leByte(1000000, 4), 0x01, 0x86, 0x01, ...leByte(4294967295, 4), 0xFF, 0xFF, 0x03];
      final g = GoiPpg.tuByte(b)!;
      expect(g.soGoi, 5);
      expect(g.soMat, 3);
      expect(g.mau.length, 2);
      expect(g.mau[0].thoiDiemUs, 1000000);
      expect(g.mau[0].ir, 0x018601);
      expect(g.mau[1].thoiDiemUs, 4294967295);
      expect(g.mau[1].ir, 0x03FFFF);
    });

    test('sai do dai thi tra null', () {
      expect(GoiPpg.tuByte([5, 0, 0, 2, 1, 2, 3, 4, 5, 6, 7]), isNull);
      expect(GoiPpg.tuByte([1, 0, 0]), isNull);
    });
  });

  test('goi ket qua gui xuong dong ho', () {
    expect(lenhKetQuaHuyetAp(LoaiKetQuaHa.ketQua, tamThu: 118, tamTruong: 76, nhip: 72), [1, 118, 76, 72]);
    expect(lenhKetQuaHuyetAp(LoaiKetQuaHa.daHieuChuan, tamThu: 300, tamTruong: 80), [2, 255, 80, 0]);
    expect(lenhKetQuaHuyetAp(LoaiKetQuaHa.khongDoDuoc), [0, 0, 0, 0]);
  });

  test('kiem tra so nhap hieu chuan', () {
    expect(kiemTraNhapHieuChuan(120, 80), isNull);
    for (final (a, b) in [(null, 80), (120, null), (80, 80), (210, 80), (120, 35), (100, 90), (75, 50), (190, 135)]) {
      expect(kiemTraNhapHieuChuan(a, b), isNotNull, reason: '$a/$b');
    }
  });

  group('Can thoi gian PPG', () {
    test('lech that < 1 ms du doc tre va gom mau', () {
      final ppg = taoPpgGia();
      final t = thoiDiemThatPpg([for (final m in ppg) m.thoiDiemUs])!;
      expect(t.length, ppg.length);
      for (var j = 0; j < t.length; j++) {
        expect((t[j] - (7000 + 10020 * j)).abs(), lessThan(1000), reason: 'mau $j');
      }
    });

    test('mat 40 mau giua chung: hai doan van dung, chi bo vung giap ranh', () {
      final ppg = taoPpgGia(boTu: 1500, boSo: 40);
      final t = thoiDiemThatPpg([for (final m in ppg) m.thoiDiemUs])!;
      var hong = 0;
      for (var i = 0; i < t.length; i++) {
        final that = 7000 + 10020 * (i < 1500 ? i : i + 40);
        if (t[i].isNaN) {
          hong++;
        } else {
          expect((t[i] - that).abs(), lessThan(1000), reason: 'mau $i');
        }
      }
      expect(hong, lessThanOrEqualTo(100));
    });

    test('buoc mau sai (12 ms) thi tra null', () {
      final ppg = taoPpgGia(buocUs: 12000);
      expect(thoiDiemThatPpg([for (final m in ppg) m.thoiDiemUs]), isNull);
    });
  });

  group('Tinh PAT', () {
    test('tim lai PAT 250 ms', () {
      final kq = tinhPat(mauEcg: taoEcgGia(), soMauThieu: 0, coTuot: false, ppg: taoPpgGia());
      expect(kq.loi, isNull);
      expect(kq.patMs!, closeTo(250, 4));
      expect(kq.soNhip, greaterThanOrEqualTo(30));
      expect(kq.nhip, closeTo(72, 2));
    });

    test('PAT ngan hon thi ra ngan hon', () {
      final kq = tinhPat(mauEcg: taoEcgGia(), soMauThieu: 0, coTuot: false, ppg: taoPpgGia(patMs: 200));
      expect(kq.patMs!, closeTo(200, 4));
    });

    test('bao loi, khong ra so, khi du lieu xau', () {
      final ecg = taoEcgGia();
      final ppg = taoPpgGia();
      expect(tinhPat(mauEcg: ecg, soMauThieu: 12, coTuot: false, ppg: ppg).loi, isNotNull);
      expect(tinhPat(mauEcg: ecg, soMauThieu: 0, coTuot: true, ppg: ppg).loi, isNotNull);
      expect(tinhPat(mauEcg: ecg, soMauThieu: 0, coTuot: false, ppg: taoPpgGia(irNen: 30000)).loi, isNotNull);
      expect(tinhPat(mauEcg: taoEcgGia(giay: 8), soMauThieu: 0, coTuot: false, ppg: taoPpgGia(giay: 8)).loi,
          isNotNull);
      final nhieu = tinhPat(mauEcg: ecg, soMauThieu: 0, coTuot: false, ppg: taoPpgGia(nhieu: true));
      expect(nhieu.loi, isNotNull);
      expect(nhieu.patMs, isNull);
    });
  });

  group('Mo hinh Poon-Zhang', () {
    final hc = HieuChuan(DateTime(2026, 11, 28, 14, 5), 120, 80, 250);

    test('PAT bang luc hieu chuan thi ra dung so hieu chuan', () {
      expect(uocLuongHuyetAp(hc, 250), (tamThu: 120, tamTruong: 80));
    });

    test('PAT ngan 10% thi huyet ap tang', () {
      final kq = uocLuongHuyetAp(hc, 225)!;
      expect(kq.tamThu, closeTo(133, 1));
      expect(kq.tamTruong, closeTo(84, 1));
    });

    test('ngoai khoang tin cay thi tra null', () {
      expect(uocLuongHuyetAp(hc, 125), isNull);
    });
  });

  group('Luu tru va Firebase', () {
    final hc = HieuChuan(DateTime(2026, 11, 28, 14, 5), 125, 82, 238.24);
    final kq = KetQuaDoHa(
      luc: DateTime(2026, 11, 28, 14, 32),
      tenNguoi: 'Thầy A',
      laHieuChuan: false,
      tamThu: 118,
      tamTruong: 76,
      nhip: 72,
      patMs: 251.37,
      soNhip: 27,
      hieuChuan: hc,
      ecgLuc: DateTime(2026, 11, 28, 14, 32).millisecondsSinceEpoch,
    );

    test('JSON huyetAp dung cau truc muc 7.4', () {
      final j = huyetApJson(kq);
      expect(j.keys.toSet(), {
        'luc', 'loai', 'tenNguoiDo', 'tamThu', 'tamTruong', 'nhip', 'patMs', 'soNhip', 'hieuChuan', 'ecgLuc', //
      });
      expect(j['luc'], kq.luc.millisecondsSinceEpoch);
      expect(j['loai'], 'do');
      expect(j['tenNguoiDo'], 'Thầy A');
      expect(j['patMs'], 251.4);
      expect(j['hieuChuan'], {
        'luc': hc.luc.millisecondsSinceEpoch, 'tamThu': 125, 'tamTruong': 82, 'patMs': 238.2, //
      });
      expect(huyetApJson(KetQuaDoHa.fromJson({...kq.toJson(), 'laHieuChuan': true}))['loai'], 'hieuChuan');
    });

    test('toJson -> tuJson giu nguyen', () {
      final lai = KetQuaDoHa.fromJson(kq.toJson());
      expect(lai.toJson(), kq.toJson());
      expect(HieuChuan.fromJson(hc.toJson()).toJson(), hc.toJson());
    });
  });
}
