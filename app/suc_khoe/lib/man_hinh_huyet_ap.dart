// Man hinh huyet ap (uoc luong PAT): chon nguoi do, hieu chuan bang may bap tay, do 30 giay, ket qua va lich su.
// Thiet ke: docs/thiet-ke-huyet-ap-pat.md muc 7.3.
import 'package:flutter/material.dart';

import 'do_huyet_ap.dart';
import 'dong_ho.dart';
import 'ho_so_huyet_ap.dart';
import 'huyet_ap.dart';

String _ngayGio(DateTime t) {
  String h(int n) => n.toString().padLeft(2, '0');
  return '${h(t.hour)}:${h(t.minute)} ${h(t.day)}/${h(t.month)}';
}

class ManHinhHuyetAp extends StatefulWidget {
  final DoHuyetAp doHuyetAp;
  final HoSoHuyetAp hoSo;
  final DongHo dongHo;
  const ManHinhHuyetAp({super.key, required this.doHuyetAp, required this.hoSo, required this.dongHo});

  @override
  State<ManHinhHuyetAp> createState() => _ManHinhHuyetApState();
}

class _ManHinhHuyetApState extends State<ManHinhHuyetAp> {
  late final Listenable _nghe = Listenable.merge([widget.doHuyetAp, widget.hoSo, widget.dongHo]);
  String? _ten;

  @override
  void dispose() {
    widget.doHuyetAp.dung(); // roi man hinh giua chung thi dung do
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Huyết áp (ước lượng)')),
      body: ListenableBuilder(
        listenable: _nghe,
        builder: (context, _) {
          final d = widget.doHuyetAp;
          final ds = widget.hoSo.ds;
          if (_ten == null || widget.hoSo.tim(_ten!) == null) _ten = ds.isEmpty ? null : ds.first.ten;
          final nguoi = _ten == null ? null : widget.hoSo.tim(_ten!);
          final dangDo = d.trangThai == TrangThaiHa.dangDo;
          final hc = nguoi?.hieuChuan;
          final cuaNguoiNay = d.tenNguoi == _ten;

          return ListView(padding: const EdgeInsets.all(16), children: [
            if (!widget.dongHo.coHuyetAp)
              Card(
                color: Colors.orange.shade50,
                child: const ListTile(
                  leading: Icon(Icons.watch_off, color: Colors.orange),
                  title: Text('Đồng hồ chưa kết nối, hoặc chưa nạp firmware 1.3 có huyết áp.'),
                ),
              ),
            Row(children: [
              const Text('Người đo: '),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _ten,
                  hint: const Text('Chưa có ai'),
                  items: [for (final n in ds) DropdownMenuItem(value: n.ten, child: Text(n.ten))],
                  onChanged: dangDo ? null : (v) => setState(() => _ten = v),
                ),
              ),
              TextButton.icon(
                onPressed: dangDo ? null : _themNguoi,
                icon: const Icon(Icons.person_add),
                label: const Text('Người mới'),
              ),
            ]),
            if (nguoi != null)
              Text(hc == null
                  ? 'Chưa hiệu chuẩn'
                  : 'Hiệu chuẩn: ${_ngayGio(hc.luc)} · ${hc.tamThu}/${hc.tamTruong} mmHg · PAT0 ${hc.patMs.round()} ms'),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: nguoi != null && !dangDo ? () => _hieuChuan(nguoi.ten) : null,
                  icon: const Icon(Icons.tune),
                  label: const Text('Hiệu chuẩn'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: hc != null && !dangDo ? () => d.doHuyetAp(nguoi!.ten) : null,
                  icon: const Icon(Icons.bloodtype),
                  label: const Text('Đo huyết áp'),
                ),
              ),
            ]),
            if (nguoi != null && hc == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Cần hiệu chuẩn trước', style: TextStyle(color: Colors.orange.shade800)),
              ),
            const SizedBox(height: 12),
            if (dangDo) _dangDo(context, d),
            if (d.trangThai == TrangThaiHa.loi && cuaNguoiNay)
              Card(
                color: Colors.red.shade50,
                child: ListTile(
                  leading: const Icon(Icons.error_outline, color: Colors.red),
                  title: Text(d.loi ?? 'Không đo được'),
                ),
              ),
            if (d.trangThai == TrangThaiHa.xong && d.ketQua != null && cuaNguoiNay) _ketQua(context, d.ketQua!),
            if (nguoi != null && nguoi.lichSu.isNotEmpty) ..._lichSu(context, nguoi),
            const SizedBox(height: 16),
            Text(
              'Ước lượng từ thời gian truyền mạch (PAT) giữa đỉnh R của điện tim và sóng mạch ở cổ tay, '
              'hiệu chuẩn một lần bằng máy bắp tay (mô hình Poon–Zhang). Sai số có thể khoảng 10 mmHg; '
              'không dùng để chẩn đoán.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ]);
        },
      ),
    );
  }

  Widget _dangDo(BuildContext context, DoHuyetAp d) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.laHieuChuan ? 'Đang đo hiệu chuẩn…' : 'Đang đo huyết áp…',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Đeo chặt đồng hồ, chạm ngón tay vào điện cực, ngồi yên, tay đặt ngang tim.'),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: d.tienDo),
            const SizedBox(height: 4),
            Row(children: [
              Text('${d.soGiay}/30 giây'),
              const Spacer(),
              TextButton(onPressed: d.dung, child: const Text('Dừng')),
            ]),
          ]),
        ),
      );

  Widget _ketQua(BuildContext context, KetQuaDoHa k) {
    final t = Theme.of(context).textTheme;
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(k.laHieuChuan ? 'Đã hiệu chuẩn' : 'Huyết áp ước lượng', style: t.titleMedium),
          Text('${k.tamThu} / ${k.tamTruong} mmHg', style: t.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text([
            if (k.nhip != null) 'Nhịp ${k.nhip}',
            'PAT ${k.patMs.round()} ms',
            '${k.soNhip} nhịp hợp lệ',
          ].join(' · ')),
        ]),
      ),
    );
  }

  List<Widget> _lichSu(BuildContext context, NguoiDoHa n) => [
        const SizedBox(height: 12),
        Text('Các lần đo của ${n.ten}', style: Theme.of(context).textTheme.titleMedium),
        for (final k in n.lichSu)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(k.laHieuChuan ? Icons.tune : Icons.bloodtype),
            title: Text(k.laHieuChuan
                ? 'Hiệu chuẩn ${k.tamThu} / ${k.tamTruong} (máy bắp tay)'
                : '${k.tamThu} / ${k.tamTruong} mmHg'),
            subtitle: Text('${_ngayGio(k.luc)} · PAT ${k.patMs.round()} ms${k.nhip == null ? '' : ' · nhịp ${k.nhip}'}'),
          ),
      ];

  Future<void> _themNguoi() async {
    final o = TextEditingController();
    final ten = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Người đo mới'),
        content: TextField(
          controller: o,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tên (vd. Thầy Nam)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(c, o.text.trim()), child: const Text('Thêm')),
        ],
      ),
    );
    if (ten == null || ten.isEmpty) return;
    await widget.hoSo.themNguoi(ten);
    if (mounted) setState(() => _ten = ten);
  }

  Future<void> _hieuChuan(String ten) async {
    final so = await showDialog<(int, int)>(context: context, builder: (_) => const _HopHieuChuan());
    if (so == null) return;
    await widget.doHuyetAp.hieuChuan(ten, so.$1, so.$2);
  }
}

/// Hop nhap so may bap tay. Tra ve (tam thu, tam truong) khi hop le.
class _HopHieuChuan extends StatefulWidget {
  const _HopHieuChuan();

  @override
  State<_HopHieuChuan> createState() => _HopHieuChuanState();
}

class _HopHieuChuanState extends State<_HopHieuChuan> {
  final _tamThu = TextEditingController(), _tamTruong = TextEditingController();
  String? _loi;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Hiệu chuẩn'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Đo bằng máy bắp tay ngay trước, cùng tư thế ngồi, rồi nhập 2 số. '
              'Sau đó chạm điện cực 30 giây để đồng hồ đo PAT.'),
          TextField(
            controller: _tamThu,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tâm thu (mmHg)'),
          ),
          TextField(
            controller: _tamTruong,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tâm trương (mmHg)'),
          ),
          if (_loi != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_loi!, style: const TextStyle(color: Colors.red)),
            ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              final s = int.tryParse(_tamThu.text.trim()), t = int.tryParse(_tamTruong.text.trim());
              final l = kiemTraNhapHieuChuan(s, t);
              if (l != null) {
                setState(() => _loi = l);
                return;
              }
              Navigator.pop(context, (s!, t!));
            },
            child: const Text('Bắt đầu đo'),
          ),
        ],
      );
}
