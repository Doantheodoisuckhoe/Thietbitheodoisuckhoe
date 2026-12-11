import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suc_khoe/do_ecg.dart';
import 'package:suc_khoe/do_huyet_ap.dart';
import 'package:suc_khoe/dong_ho.dart';
import 'package:suc_khoe/ho_so_huyet_ap.dart';
import 'package:suc_khoe/man_hinh_huyet_ap.dart';

/// Nut (Filled/Outlined...) chua dong chu [chu].
Finder nut(String chu) =>
    find.ancestor(of: find.text(chu), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));

void main() {
  late HoSoHuyetAp hoSo;
  late DoEcg doEcg;
  late DoHuyetAp d;

  Future<void> moManHinh(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: ManHinhHuyetAp(doHuyetAp: d, hoSo: hoSo, dongHo: DongHo())));
    await tester.pump();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    hoSo = HoSoHuyetAp();
    await hoSo.tai();
    doEcg = DoEcg(guiLenh: (_) async {}, luu: (_) async {}, coEcg: () => true);
    d = DoHuyetAp(
      doEcg: doEcg,
      hoSo: hoSo,
      coHuyetAp: () => true,
      guiKetQua: (_) async {},
      taiLen: (_) async {},
    );
  });

  testWidgets('chua co nguoi do thi nut Do huyet ap bi mo', (tester) async {
    await moManHinh(tester);
    expect(tester.widget<ButtonStyleButton>(nut('Đo huyết áp')).onPressed, isNull);
    expect(tester.widget<ButtonStyleButton>(nut('Hiệu chuẩn')).onPressed, isNull);
    expect(find.textContaining('không dùng để chẩn đoán'), findsOneWidget);
  });

  testWidgets('co nguoi nhung chua hieu chuan: chi bam duoc Hieu chuan', (tester) async {
    await hoSo.themNguoi('Thầy A');
    await moManHinh(tester);
    expect(find.text('Thầy A'), findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(nut('Hiệu chuẩn')).onPressed, isNotNull);
    expect(tester.widget<ButtonStyleButton>(nut('Đo huyết áp')).onPressed, isNull);
    expect(find.text('Cần hiệu chuẩn trước'), findsOneWidget);
  });

  testWidgets('nhap hieu chuan 100/90 thi bao loi, khong bat dau do', (tester) async {
    await hoSo.themNguoi('Thầy A');
    await moManHinh(tester);
    await tester.tap(nut('Hiệu chuẩn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '100');
    await tester.enterText(find.byType(TextField).at(1), '90');
    await tester.tap(nut('Bắt đầu đo'));
    await tester.pumpAndSettle();
    expect(find.text('Tâm thu phải lớn hơn tâm trương ít nhất 15 mmHg.'), findsOneWidget);
    expect(d.trangThai, TrangThaiHa.chuaDo);
  });
}
