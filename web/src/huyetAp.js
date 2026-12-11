// Hien thi 1 muc huyet ap (uoc luong PAT) tu Firebase: /nguoiDung/{uid}/huyetAp/{luc}
// Cau truc: docs/thiet-ke-huyet-ap-pat.md muc 7.4. App ghi, web chi doc.

/** Mot dong trong danh sach: { ten, chinh, phu }. */
export function dongHuyetAp(x) {
  const ten = x.tenNguoiDo || 'Chưa đặt tên'
  if (x.loai === 'hieuChuan') {
    return { ten, chinh: `Hiệu chuẩn ${x.tamThu} / ${x.tamTruong}`, phu: 'máy bắp tay' }
  }
  const phu = [x.nhip ? `nhịp ${x.nhip}` : null, `PAT ${Math.round(x.patMs)} ms`].filter(Boolean).join(' · ')
  return { ten, chinh: `${x.tamThu} / ${x.tamTruong} mmHg`, phu }
}
