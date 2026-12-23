from app.models import Kategori
from tests.conftest import daftar_dan_login


def test_crud_kegiatan_dan_daftar_kategori(client, auth):
    kat = client.get("/kategori", headers=auth)
    assert kat.status_code == 200
    assert [x["nama"] for x in kat.json()] == [
        "Makan",
        "Transport",
        "Belajar",
        "Hiburan",
        "Lainnya",
    ]

    buat = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Beli buku",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 30000,
            "kategori_id": 3,
        },
    )
    assert buat.status_code == 201
    data = buat.json()
    assert data["kategori"] == "Belajar"
    kid = data["id"]

    daftar = client.get("/kegiatan", headers=auth, params={"q": "buku"})
    assert daftar.status_code == 200
    assert daftar.headers["X-Total-Count"] == "1"
    assert daftar.json()[0]["id"] == kid

    detail = client.get(f"/kegiatan/{kid}", headers=auth)
    assert detail.status_code == 200

    patch = client.patch(f"/kegiatan/{kid}", headers=auth, json={"selesai": True})
    assert patch.status_code == 200
    assert patch.json()["selesai"] is True

    put = client.put(
        f"/kegiatan/{kid}",
        headers=auth,
        json={
            "judul": "Beli buku revisi",
            "tanggal": "2026-10-05",
            "selesai": True,
            "tipe": "pengeluaran",
            "nominal": 35000,
            "kategori_id": 3,
        },
    )
    assert put.status_code == 200
    assert put.json()["nominal"] == 35000

    hapus = client.delete(f"/kegiatan/{kid}", headers=auth)
    assert hapus.status_code == 204
    assert client.get(f"/kegiatan/{kid}", headers=auth).status_code == 404


def test_aturan_bisnis_dan_patch_validasi(client, auth):
    # Tipe tanpa menormalkan nominal menjadi 0 dan kategori_id menjadi None.
    tanpa = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Membaca modul",
            "tanggal": "2026-10-05",
            "tipe": "tanpa",
            "nominal": 5000,
            "kategori_id": 1,
        },
    )
    assert tanpa.status_code == 201
    assert tanpa.json()["nominal"] == 0
    assert tanpa.json()["kategori_id"] is None
    assert tanpa.json()["kategori"] == "-"
    kid = tanpa.json()["id"]

    # Nominal <= 0 untuk pengeluaran ditolak.
    nol = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Jajan",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 0,
            "kategori_id": 1,
        },
    )
    assert nol.status_code == 422

    # Pengeluaran tanpa kategori_id atau id 99 ditolak.
    tanpa_kat = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Jajan",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 10000,
        },
    )
    assert tanpa_kat.status_code == 422

    kat_99 = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Jajan",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 10000,
            "kategori_id": 99,
        },
    )
    assert kat_99.status_code == 422

    # PATCH mengubah tipe ke pengeluaran tanpa nominal > 0 harus tetap ditolak 422.
    patch_gagal = client.patch(
        f"/kegiatan/{kid}",
        headers=auth,
        json={"tipe": "pengeluaran", "kategori_id": 1},
    )
    assert patch_gagal.status_code == 422


def test_isolasi_antar_pengguna_dan_kategori_nonaktif(client, db_session, auth):
    res = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Data Budi",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 20000,
            "kategori_id": 4,
        },
    )
    assert res.status_code == 201
    kid = res.json()["id"]

    # Pengguna lain tidak bisa melihat, mengubah, atau menghapus data Budi.
    auth_siti = daftar_dan_login(client, "siti@contoh.id")
    assert client.get(f"/kegiatan/{kid}", headers=auth_siti).status_code == 404
    assert client.patch(f"/kegiatan/{kid}", headers=auth_siti, json={"selesai": True}).status_code == 404
    assert client.delete(f"/kegiatan/{kid}", headers=auth_siti).status_code == 404

    # Nonaktifkan kategori 4 (Hiburan): data baru ditolak, data lama tetap bisa diubah.
    with db_session() as db:
        kat = db.get(Kategori, 4)
        kat.aktif = False
        db.commit()

    baru = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Nonton baru",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 45000,
            "kategori_id": 4,
        },
    )
    assert baru.status_code == 422

    ubah_lama = client.put(
        f"/kegiatan/{kid}",
        headers=auth,
        json={
            "judul": "Data Budi diperbarui",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 22000,
            "kategori_id": 4,
        },
    )
    assert ubah_lama.status_code == 200
    assert ubah_lama.json()["kategori"] == "Hiburan"
