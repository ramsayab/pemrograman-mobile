from datetime import date, timedelta

from app.models import Pengumuman


def test_pengumuman_wajib_login(client):
    res = client.get("/pengumuman")
    assert res.status_code == 401


def test_pengumuman_hanya_mengembalikan_yang_aktif_dan_sedang_tayang(
    client, auth, db_session
):
    hari_ini = date.today()
    with db_session() as db:
        db.add_all([
            Pengumuman(
                judul="Tayang Biasa",
                isi="Info umum minggu ini",
                penting=False,
                mulai_tayang=hari_ini - timedelta(days=1),
                selesai_tayang=hari_ini + timedelta(days=3),
                aktif=True,
            ),
            Pengumuman(
                judul="Tayang Penting",
                isi="Pemeliharaan server malam ini",
                penting=True,
                mulai_tayang=hari_ini,
                selesai_tayang=hari_ini + timedelta(days=1),
                aktif=True,
            ),
            Pengumuman(
                judul="Terjadwal Besok",
                isi="Belum saatnya tampil",
                penting=False,
                mulai_tayang=hari_ini + timedelta(days=2),
                selesai_tayang=hari_ini + timedelta(days=5),
                aktif=True,
            ),
            Pengumuman(
                judul="Sudah Berakhir",
                isi="Pengumuman minggu lalu",
                penting=False,
                mulai_tayang=hari_ini - timedelta(days=10),
                selesai_tayang=hari_ini - timedelta(days=2),
                aktif=True,
            ),
            Pengumuman(
                judul="Dinonaktifkan Admin",
                isi="Tidak boleh muncul",
                penting=True,
                mulai_tayang=hari_ini - timedelta(days=1),
                selesai_tayang=hari_ini + timedelta(days=2),
                aktif=False,
            ),
        ])
        db.commit()

    res = client.get("/pengumuman", headers=auth)
    assert res.status_code == 200
    data = res.json()
    # Penting diurutkan lebih dulu, dan yang terjadwal/berakhir/nonaktif disaring keluar.
    assert [item["judul"] for item in data] == ["Tayang Penting", "Tayang Biasa"]
    assert data[0]["penting"] is True
