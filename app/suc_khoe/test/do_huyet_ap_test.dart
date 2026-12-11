import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suc_khoe/do_ecg.dart';
import 'package:suc_khoe/do_huyet_ap.dart';
import 'package:suc_khoe/giao_thuc.dart';
import 'package:suc_khoe/ho_so_huyet_ap.dart';
import 'package:suc_khoe/huyet_ap.dart';

import 'tin_hieu_gia.dart';

/// Gui mot lan do giong dong ho: goi PPG (34 mau/goi) roi goi ECG (25 mau/goi, goi cuoi co co "het").
void chayLanDo(DoEcg doEcg, DoHuyetAp d, List<int> ecg, List<MauPpg> ppg) {
  for (var i = 0, so = 0; i < ppg.length; i += 34, so++) {
    d.nhanGoiPpg(GoiPpg(so, 0, ppg.sublist(i, i + 34 > ppg.length ? ppg.length : i + 34)));
  }
  for (var i = 0, so = 0; i < ecg.length; i += 25, so++) {
    final cuoi = i + 25 >= ecg.length;
    doEcg.nhanGoi(GoiEcg(so, false, cuoi, ecg.sublist(i, cuoi ? ecg.length : i + 25)));
  }
}

void main() {
  late List<List<int>> lenhEcg, ketQuaGui;
  late List<Map<String, Object?>> taiLen;
  late bool coHa;
  late DoEcg doEcg;
  late HoSoHuyetAp hoSo;
  late DoHuyetAp d;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    lenhEcg = [];
    ketQuaGui = [];
    taiLen = [];
    coHa = true;
    doEcg = DoEcg(guiLenh: (l) async => lenhEcg.add(l), luu: (_) async {}, coEcg: () => true);
    hoSo = HoSoHuyetAp();
    await hoSo.tai();
    d = DoHuyetAp(
      doEcg: doEcg,
      hoSo: hoSo,
      coHuyetAp: () => coHa,
      guiKetQua: (g) async => ketQuaGui.add(g),
      taiLen: (j) async => taiLen.add(j),
    );
  });

  tearDown(() => doEcg.dispose());

  test('dong ho firmware cu (khong co dac tinh huyet ap): bao nap firmware 1.3, khong gui gi', () async {
    coHa = false;
    await hoSo.themNguoi('A');
    await d.hieuChuan('A', 120, 80);
    expect(d.trangThai, TrangThaiHa.loi);
    expect(d.loi, contains('firmware 1.3'));
    expect(lenhEcg, isEmpty);
    expect(ketQuaGui, isEmpty);
  });

  test('so nhap sai thi khong bat dau do', () async {
    await hoSo.themNguoi('A');
    await d.hieuChuan('A', 100, 90);
    expect(d.trangThai, TrangThaiHa.loi);
    expect(d.loi, isNotNull);
    expect(lenhEcg, isEmpty);
  });

  test('chua hieu chuan thi khong do', () async {
    await hoSo.themNguoi('A');
    await d.doHuyetAp('A');
    expect(d.trangThai, TrangThaiHa.loi);
    expect(lenhEcg, isEmpty);
  });

  test('hieu chuan roi do: luu hieu chuan, gui dong ho, tai len Firebase', () async {
    await hoSo.themNguoi('A');
    await d.hieuChuan('A', 120, 80);
    expect(lenhEcg, [lenhBatDauEcg]);
    chayLanDo(doEcg, d, taoEcgGia(), taoPpgGia(patMs: 250));
    await pumpEventQueue();

    expect(d.trangThai, TrangThaiHa.xong);
    final hc = hoSo.tim('A')!.hieuChuan!;
    expect(hc.tamThu, 120);
    expect(hc.tamTruong, 80);
    expect(hc.patMs, closeTo(250, 4));
    expect(ketQuaGui.last.sublist(0, 3), [2, 120, 80]);
    expect(ketQuaGui.last[3], closeTo(72, 2));
    expect(taiLen.single['loai'], 'hieuChuan');
    expect(taiLen.single['tenNguoiDo'], 'A');

    // Lan do sau: PAT ngan 10% -> huyet ap tang (Poon-Zhang: ~133/84)
    await d.doHuyetAp('A');
    chayLanDo(doEcg, d, taoEcgGia(), taoPpgGia(patMs: 225));
    await pumpEventQueue();
    expect(d.trangThai, TrangThaiHa.xong);
    expect(d.ketQua!.tamThu, closeTo(133, 2));
    expect(d.ketQua!.tamTruong, closeTo(84, 2));
    expect(ketQuaGui.last[0], 1);
    expect(taiLen.last['loai'], 'do');
    expect(hoSo.tim('A')!.lichSu.length, 2);
  });

  test('mat ket noi giua chung: bao loi, gui "khong do duoc", khong tai len', () async {
    await hoSo.themNguoi('A');
    await d.hieuChuan('A', 120, 80);
    doEcg.matKetNoi();
    await pumpEventQueue();
    expect(d.trangThai, TrangThaiHa.loi);
    expect(ketQuaGui, [
      [0, 0, 0, 0],
    ]);
    expect(taiLen, isEmpty);
    expect(hoSo.tim('A')!.hieuChuan, isNull);
  });

  test('goi PPG toi khi khong do huyet ap thi bo qua', () async {
    d.nhanGoiPpg(GoiPpg(0, 0, taoPpgGia().sublist(0, 34)));
    expect(d.soMauPpg, 0);
    await hoSo.themNguoi('A');
    await d.hieuChuan('A', 120, 80);
    expect(d.soMauPpg, 0);
    d.nhanGoiPpg(GoiPpg(0, 0, taoPpgGia().sublist(0, 34)));
    expect(d.soMauPpg, 34);
    await d.dung();
    expect(d.trangThai, TrangThaiHa.chuaDo);
    expect(d.soMauPpg, 0);
    d.nhanGoiPpg(GoiPpg(1, 0, taoPpgGia().sublist(0, 34)));
    expect(d.soMauPpg, 0);
  });

  test('ho so luu lai sau khi mo app, lich su giu 10 lan', () async {
    await hoSo.themNguoi('Cô B');
    final hc = HieuChuan(DateTime(2026, 11, 28, 14), 125, 82, 240);
    for (var i = 0; i < 12; i++) {
      await hoSo.luuKetQua(KetQuaDoHa(
        luc: DateTime(2026, 11, 28, 14, i),
        tenNguoi: 'Cô B',
        laHieuChuan: i == 0,
        tamThu: 120 + i,
        tamTruong: 80,
        nhip: 70,
        patMs: 240,
        soNhip: 30,
        hieuChuan: hc,
        ecgLuc: i,
      ));
    }
    final lai = HoSoHuyetAp();
    await lai.tai();
    final b = lai.tim('Cô B')!;
    expect(b.hieuChuan!.tamThu, 125);
    expect(b.lichSu.length, 10);
    expect(b.lichSu.first.tamThu, 131); // moi nhat truoc
  });
}
