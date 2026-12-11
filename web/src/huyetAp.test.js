import { test } from 'node:test'
import assert from 'node:assert/strict'
import { dongHuyetAp } from './huyetAp.js'

const hc = { luc: 1795897500000, tamThu: 125, tamTruong: 82, patMs: 238.2 }

test('dong ket qua do: so huyet ap, nhip va PAT', () => {
  const x = { luc: 1795897800000, loai: 'do', tenNguoiDo: 'Thầy A', tamThu: 118, tamTruong: 76, nhip: 72,
    patMs: 251.4, soNhip: 27, hieuChuan: hc, ecgLuc: 1795897800000 }
  assert.deepEqual(dongHuyetAp(x), { ten: 'Thầy A', chinh: '118 / 76 mmHg', phu: 'nhịp 72 · PAT 251 ms' })
})

test('dong hieu chuan: ghi so may bap tay', () => {
  const x = { luc: 1795897500000, loai: 'hieuChuan', tenNguoiDo: 'Cô B', tamThu: 125, tamTruong: 82, nhip: 70,
    patMs: 238.2, soNhip: 30, hieuChuan: hc, ecgLuc: 1795897500000 }
  assert.deepEqual(dongHuyetAp(x), { ten: 'Cô B', chinh: 'Hiệu chuẩn 125 / 82', phu: 'máy bắp tay' })
})

test('thieu nhip thi khong ghi nhip', () => {
  const x = { luc: 1, loai: 'do', tenNguoiDo: 'Thầy A', tamThu: 130, tamTruong: 85, nhip: null, patMs: 240,
    soNhip: 20, hieuChuan: hc, ecgLuc: 1 }
  const d = dongHuyetAp(x)
  assert.equal(d.phu, 'PAT 240 ms')
  assert.ok(!d.phu.includes('nhịp'))
})

test('thieu ten nguoi do', () => {
  assert.equal(dongHuyetAp({ luc: 1, loai: 'do', tamThu: 120, tamTruong: 80, patMs: 250 }).ten, 'Chưa đặt tên')
})
