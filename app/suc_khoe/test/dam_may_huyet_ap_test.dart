import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:suc_khoe/dam_may.dart';
import 'package:suc_khoe/giao_thuc.dart';
import 'package:suc_khoe/huyet_ap.dart';

void main() {
  late List<http.Request> yeuCau;
  late int maDb;
  late DamMay dm;
  final now = DateTime(2026, 11, 28, 14, 30);

  setUp(() {
    yeuCau = [];
    maDb = 200;
    dm = DamMay(
      bayGio: () => now,
      client: MockClient((r) async {
        yeuCau.add(r);
        if (r.url.host == 'identitytoolkit.googleapis.com') {
          return http.Response(
              '{"idToken":"tok","refreshToken":"ref","localId":"uid1","expiresIn":"3600"}', 200);
        }
        return http.Response('null', maDb);
      }),
    );
  });

  final kq = huyetApJson(KetQuaDoHa(
    luc: DateTime(2026, 11, 28, 14, 32),
    tenNguoi: 'Thầy A',
    laHieuChuan: false,
    tamThu: 118,
    tamTruong: 76,
    nhip: 72,
    patMs: 251.37,
    soNhip: 27,
    hieuChuan: HieuChuan(DateTime(2026, 11, 28, 14, 5), 125, 82, 238.24),
    ecgLuc: DateTime(2026, 11, 28, 14, 32).millisecondsSinceEpoch,
  ));

  test('huyet ap: ghi vao huyetAp/{luc}, mat mang thi gui lai, gui xong khong gui lai', () async {
    await dm.dangNhap('KEY', 'https://abc', 'a@b.vn', 'dung');
    maDb = 500;
    await dm.nhanHuyetAp(kq);
    expect(dm.loi, isNotNull);

    maDb = 200;
    yeuCau.clear();
    await dm.nhanSoDo(
        SoDo(dangDeo: true, nhipTim: 70, spo2: 97, nhietDo: 33.4, pinMv: 4000, pinPhanTram: 78, canhBaoCho: 0),
        ketNoi: true);
    final ha = yeuCau.where((r) => r.url.path.contains('/huyetAp/')).single;
    expect(ha.url.path, '/nguoiDung/uid1/huyetAp/${kq['luc']}.json');
    expect(ha.method, 'PUT');
    final j = jsonDecode(ha.body);
    expect(j['tamThu'], 118);
    expect(j['tenNguoiDo'], 'Thầy A');
    expect(j['hieuChuan']['tamThu'], 125);
    expect(dm.loi, isNull);

    yeuCau.clear();
    await dm.nhanSoDo(
        SoDo(dangDeo: true, nhipTim: 70, spo2: 97, nhietDo: 33.4, pinMv: 4000, pinPhanTram: 78, canhBaoCho: 0),
        ketNoi: true);
    expect(yeuCau.where((r) => r.url.path.contains('/huyetAp/')), isEmpty);
  });

  test('chua dang nhap thi khong gui', () async {
    await dm.nhanHuyetAp(kq);
    expect(yeuCau, isEmpty);
  });
}
