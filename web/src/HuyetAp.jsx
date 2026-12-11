// Khoi "Huyet ap (uoc luong)": 20 lan do / hieu chuan gan nhat, moi truoc.
// Du lieu app ghi o /nguoiDung/{uid}/huyetAp/{luc} (docs/thiet-ke-huyet-ap-pat.md muc 7.4).
import { dongHuyetAp } from './huyetAp.js'
import { ngayGio } from './tinhTrang.js'

export function KhoiHuyetAp({ ds, bayGio }) {
  return (
    <section className="khoi" aria-labelledby="tieu-de-huyet-ap">
      <h2 id="tieu-de-huyet-ap">Huyết áp (ước lượng)</h2>
      {ds.length === 0 ? (
        <p className="trong">
          Chưa có lần đo huyết áp nào. Trong app, chọn người đo, hiệu chuẩn bằng máy bắp tay rồi bấm Đo huyết áp
          (chạm điện cực 30 giây); kết quả sẽ hiện ở đây.
        </p>
      ) : (
        <ol className="dong-thoi-gian">
          {ds.map((x) => {
            const d = dongHuyetAp(x)
            return (
              <li key={x.luc} className={x.loai === 'hieuChuan' ? 'ha-hieu-chuan' : 'ha-do'}>
                <div className="thoi-diem">{ngayGio(x.luc, bayGio)}</div>
                <div className="mo-ta">
                  <strong className="so-ha">{d.chinh}</strong> <span>{d.ten}</span>
                  <div className="phu-canh-bao">{d.phu}</div>
                </div>
              </li>
            )
          })}
        </ol>
      )}
      <p className="ghi-chu-ha">
        Ước lượng từ thời gian truyền mạch (PAT), hiệu chuẩn bằng máy bắp tay. Không dùng để chẩn đoán.
      </p>
    </section>
  )
}
