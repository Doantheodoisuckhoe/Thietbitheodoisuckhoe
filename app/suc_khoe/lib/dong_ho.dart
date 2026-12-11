// Ket noi BLE voi dong ho, nhan So do / Canh bao, tu ket noi lai khi mat ket noi.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'giao_thuc.dart';
import 'huyet_ap.dart';

enum TrangThai { tatBluetooth, dangTim, dangKetNoi, daKetNoi, matKetNoi }

extension MoTaTrangThai on TrangThai {
  String get moTa => switch (this) {
        TrangThai.tatBluetooth => 'Bluetooth đang tắt',
        TrangThai.dangTim => 'Đang tìm đồng hồ...',
        TrangThai.dangKetNoi => 'Đang kết nối...',
        TrangThai.daKetNoi => 'Đã kết nối',
        TrangThai.matKetNoi => 'Mất kết nối, đang thử lại...',
      };
}

class DongHo extends ChangeNotifier {
  static const _khoaId = 'dong_ho_id';
  static const _khoaThoiGianSang = 'thoi_gian_sang_man_hinh';
  static final _guidDichVu = Guid(uuidDichVu);

  /// Ham xu ly khi co goi Canh bao (main.dart gan vao XuLyCanhBao).
  void Function(CanhBao)? khiCoCanhBao;
  void Function(SoDo)? khiCoSoDo;
  void Function()? khiMatKetNoi;
  void Function(GoiEcg)? khiCoGoiEcg;
  void Function(GoiPpg)? khiCoGoiPpg; // huyet ap: song PPG trong luc do ECG

  TrangThai trangThai = TrangThai.dangTim;
  SoDo? soDo;
  String? id;
  String? loi;

  /// Bam nut thi man dong ho sang bao nhieu giay (mot trong thoiGianSangChoChon).
  int thoiGianSang = thoiGianSangMacDinh;

  BluetoothDevice? _thietBi;
  BluetoothCharacteristic? _dtLenh;
  BluetoothCharacteristic? _dtEcg;
  BluetoothCharacteristic? _dtPpg;
  BluetoothCharacteristic? _dtKetQuaHa;

  /// Dong ho co dac tinh ECG (firmware tu 28/10/2026).
  bool get coEcg => _dtEcg != null && trangThai == TrangThai.daKetNoi;

  /// Dong ho co dac tinh PPG va ket qua huyet ap (firmware 1.3, sketch ble_suc_khoe_huyet_ap).
  bool get coHuyetAp => coEcg && _dtPpg != null && _dtKetQuaHa != null;
  final List<StreamSubscription> _dangNghe = [];
  StreamSubscription? _ngheTrangThai;
  bool _dangChay = false;
  bool _dangCaiDat = false;

  void _dat(TrangThai t) {
    trangThai = t;
    notifyListeners();
  }

  Future<void> batDau() async {
    if (_dangChay) return;
    _dangChay = true;
    final prefs = await SharedPreferences.getInstance();
    id = prefs.getString(_khoaId);
    final sang = prefs.getInt(_khoaThoiGianSang);
    if (sang != null && thoiGianSangChoChon.contains(sang)) thoiGianSang = sang;

    FlutterBluePlus.adapterState.listen((s) {
      if (s == BluetoothAdapterState.on) {
        if (trangThai == TrangThai.tatBluetooth) _ketNoi();
      } else if (s == BluetoothAdapterState.off) {
        _dat(TrangThai.tatBluetooth);
      }
    });
    if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.off) {
      _dat(TrangThai.tatBluetooth);
      return;
    }
    await _ketNoi();
  }

  /// Quen dong ho da luu va tim lai tu dau (khi doi dong ho khac).
  Future<void> quenDongHo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_khoaId);
    id = null;
    await _thietBi?.disconnect();
    _thietBi = null;
    await _ketNoi();
  }

  Future<void> _ketNoi() async {
    loi = null;
    try {
      if (id == null) {
        _dat(TrangThai.dangTim);
        final tb = await _tim();
        if (tb == null) {
          loi = 'Không thấy đồng hồ. Kiểm tra đồng hồ đã bật và ở gần điện thoại.';
          _dat(TrangThai.matKetNoi);
          Future.delayed(const Duration(seconds: 5), _ketNoi);
          return;
        }
        id = tb.remoteId.str;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_khoaId, id!);
      }
      _dat(TrangThai.dangKetNoi);
      _thietBi = BluetoothDevice.fromId(id!);
      await _ngheTrangThai?.cancel();
      _ngheTrangThai = _thietBi!.connectionState.listen(_khiDoiTrangThai);
      // autoConnect: Android tu ket noi lai moi khi dong ho vao tam, ke ca khi app chay nen.
      // License.nonprofit: do an sinh vien (truong hoc) duoc dung mien phi theo giay phep FlutterBluePlus.
      await _thietBi!.connect(license: License.nonprofit, autoConnect: true, mtu: null);
    } catch (e) {
      loi = 'Lỗi kết nối: $e';
      _dat(TrangThai.matKetNoi);
      Future.delayed(const Duration(seconds: 5), _ketNoi);
    }
  }

  Future<BluetoothDevice?> _tim() async {
    final thay = Completer<BluetoothDevice?>();
    final sub = FlutterBluePlus.onScanResults.listen((ds) {
      for (final r in ds) {
        if (!thay.isCompleted) thay.complete(r.device);
      }
    });
    await FlutterBluePlus.startScan(
      withServices: [_guidDichVu],
      withNames: const [tenDongHo],
      timeout: const Duration(seconds: 15),
    );
    // startScan co timeout tra ve ngay; doi ket qua hoac het 15 giay.
    final tb = await thay.future.timeout(const Duration(seconds: 16), onTimeout: () => null);
    await sub.cancel();
    await FlutterBluePlus.stopScan();
    return tb;
  }

  Future<void> _khiDoiTrangThai(BluetoothConnectionState s) async {
    if (s == BluetoothConnectionState.connected) {
      await _caiDatSauKhiKetNoi();
    } else if (s == BluetoothConnectionState.disconnected) {
      for (final d in _dangNghe) {
        await d.cancel();
      }
      _dangNghe.clear();
      _dtLenh = null;
      _dtEcg = null;
      _dtPpg = null;
      _dtKetQuaHa = null;
      if (trangThai != TrangThai.tatBluetooth && trangThai != TrangThai.dangKetNoi) {
        _dat(TrangThai.matKetNoi);
      }
      if (soDo != null) khiMatKetNoi?.call();
    }
  }

  Future<void> _caiDatSauKhiKetNoi() async {
    if (_dangCaiDat) return;
    _dangCaiDat = true;
    try {
      final tb = _thietBi!;
      final dsDichVu = await tb.discoverServices();
      final dv = dsDichVu.where((d) => d.uuid == _guidDichVu).firstOrNull;
      if (dv == null) {
        loi = 'Thiết bị này không phải đồng hồ của đồ án (thiếu service $uuidDichVu).';
        notifyListeners();
        return;
      }
      BluetoothCharacteristic dt(String u) => dv.characteristics.firstWhere((c) => c.uuid == Guid(u));
      final dtSoDo = dt(uuidSoDo);
      final dtCanhBao = dt(uuidCanhBao);
      _dtLenh = dt(uuidLenh);

      final s1 = dtSoDo.onValueReceived.listen((b) {
        final s = SoDo.tuByte(b);
        if (s != null) {
          soDo = s;
          khiCoSoDo?.call(s);
          notifyListeners();
        }
      });
      final s2 = dtCanhBao.onValueReceived.listen((b) {
        final c = CanhBao.tuByte(b);
        if (c != null) khiCoCanhBao?.call(c);
      });
      _dangNghe.addAll([s1, s2]);
      await dtSoDo.setNotifyValue(true);
      await dtCanhBao.setNotifyValue(true);

      // ECG (firmware cu khong co): xin MTU lon de moi goi chua 25 mau thay vi 8.
      final dtEcg = dv.characteristics.where((c) => c.uuid == Guid(uuidEcg)).firstOrNull;
      if (dtEcg != null) {
        try {
          await tb.requestMtu(247);
        } catch (_) {
          // Khong xin duoc thi dong ho tu dung goi nho.
        }
        _dangNghe.add(dtEcg.onValueReceived.listen((b) {
          final g = GoiEcg.tuByte(b);
          if (g != null) khiCoGoiEcg?.call(g);
        }));
        await dtEcg.setNotifyValue(true);
      }
      _dtEcg = dtEcg;

      // Huyet ap (firmware 1.3; firmware cu khong co thi bo qua): song PPG + ghi ket qua de dong ho hien.
      final dtPpg = dv.characteristics.where((c) => c.uuid == Guid(uuidPpg)).firstOrNull;
      if (dtPpg != null) {
        _dangNghe.add(dtPpg.onValueReceived.listen((b) {
          final g = GoiPpg.tuByte(b);
          if (g != null) khiCoGoiPpg?.call(g);
        }));
        await dtPpg.setNotifyValue(true);
      }
      _dtPpg = dtPpg;
      _dtKetQuaHa = dv.characteristics.where((c) => c.uuid == Guid(uuidKetQuaHuyetAp)).firstOrNull;
      loi = null;
      _dat(TrangThai.daKetNoi);

      // Dong bo gio cho man hinh dong ho (firmware cu bo qua lenh nay).
      await guiLenh(lenhDatGio(DateTime.now()));
      // Dong ho khong luu thoi gian sang vao flash: gui lai moi lan ket noi (firmware cu bo qua).
      await guiLenh(lenhThoiGianSang(thoiGianSang));

      // Canh bao xay ra luc chua ket noi: doc gia tri dang cho tren dong ho.
      final c = CanhBao.tuByte(await dtCanhBao.read());
      if (c != null) khiCoCanhBao?.call(c);
    } catch (e) {
      loi = 'Lỗi đọc dữ liệu: $e';
      notifyListeners();
    } finally {
      _dangCaiDat = false;
    }
  }

  /// Ghi ket qua huyet ap xuong dong ho (4 byte, xem lenhKetQuaHuyetAp trong huyet_ap.dart).
  Future<void> guiKetQuaHuyetAp(List<int> goi) async {
    final dt = _dtKetQuaHa;
    if (dt == null) return;
    try {
      await dt.write(goi, withoutResponse: false);
    } catch (_) {
      // Mat ket noi giua chung: ket qua van co tren app va Firebase.
    }
  }

  /// Doi thoi gian sang man hinh: luu lai, dang ket noi thi gui ngay (lan bam nut sau tren dong ho moi ap dung).
  Future<void> datThoiGianSang(int giay) async {
    if (!thoiGianSangChoChon.contains(giay) || giay == thoiGianSang) return;
    thoiGianSang = giay;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_khoaThoiGianSang, giay);
    if (trangThai == TrangThai.daKetNoi) await guiLenh(lenhThoiGianSang(giay));
  }

  Future<void> guiLenh(List<int> lenh) async {
    final dt = _dtLenh;
    if (dt == null) return;
    try {
      await dt.write(lenh, withoutResponse: false);
    } catch (_) {
      // Mat ket noi giua chung: dong ho se gui lai canh bao, app se xac nhan lai.
    }
  }
}
