import os

from app.config import settings

JPG = b"\xff\xd8\xff\xe0" + b"0" * 100
PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 100


def _unggah(client, auth, kid, isi=JPG, jenis="image/jpeg", nama="struk.jpg"):
    return client.post(
        f"/kegiatan/{kid}/bukti",
        headers=auth,
        files={"berkas": (nama, isi, jenis)},
    )


def test_unggah_unduh_dan_ganti_foto_menghapus_berkas_lama(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]

    res1 = _unggah(client, auth, kid, isi=JPG, jenis="image/jpeg")
    assert res1.status_code == 200
    path1 = res1.json()["bukti"]
    assert path1 is not None and path1.startswith("uploads/") and path1.endswith(".jpg")

    unduh = client.get(f"/{path1}")
    assert unduh.status_code == 200
    assert unduh.content == JPG

    # Ganti foto dengan PNG: berkas lama harus terhapus dari disk.
    res2 = _unggah(client, auth, kid, isi=PNG, jenis="image/png", nama="struk.png")
    assert res2.status_code == 200
    path2 = res2.json()["bukti"]
    assert path2.endswith(".png")
    assert not os.path.exists(os.path.join(settings.upload_dir, os.path.basename(path1)))
    assert os.path.exists(os.path.join(settings.upload_dir, os.path.basename(path2)))


def test_validasi_format_magic_bytes_ukuran_dan_tipe_tanpa(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]

    # PDF ditolak 415.
    pdf = _unggah(client, auth, kid, isi=b"%PDF-1.4...", jenis="application/pdf", nama="struk.pdf")
    assert pdf.status_code == 415

    # Berkas teks menyamar sebagai image/jpeg ditolak 415 (magic bytes tidak cocok).
    palsu = _unggah(client, auth, kid, isi=b"bukan gambar", jenis="image/jpeg", nama="palsu.jpg")
    assert palsu.status_code == 415

    # Berkas lebih dari 2 MB ditolak 413.
    terlalu_besar = b"\xff\xd8\xff\xe0" + b"a" * (settings.maks_ukuran_bukti + 10)
    besar = _unggah(client, auth, kid, isi=terlalu_besar, jenis="image/jpeg")
    assert besar.status_code == 413

    # Kegiatan tipe tanpa uang ditolak 400.
    tanpa = client.post(
        "/kegiatan",
        headers=auth,
        json={"judul": "Olahraga", "tanggal": "2026-10-05", "tipe": "tanpa"},
    ).json()
    res_tanpa = _unggah(client, auth, tanpa["id"])
    assert res_tanpa.status_code == 400


def test_hapus_bukti_dan_hapus_kegiatan_menghapus_berkas(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]
    path1 = _unggah(client, auth, kid).json()["bukti"]
    file1 = os.path.join(settings.upload_dir, os.path.basename(path1))
    assert os.path.exists(file1)

    hapus_foto = client.delete(f"/kegiatan/{kid}/bukti", headers=auth)
    assert hapus_foto.status_code == 200
    assert hapus_foto.json()["bukti"] is None
    assert not os.path.exists(file1)

    path2 = _unggah(client, auth, kid).json()["bukti"]
    file2 = os.path.join(settings.upload_dir, os.path.basename(path2))
    assert os.path.exists(file2)

    hapus_keg = client.delete(f"/kegiatan/{kid}", headers=auth)
    assert hapus_keg.status_code == 204
    assert not os.path.exists(file2)
