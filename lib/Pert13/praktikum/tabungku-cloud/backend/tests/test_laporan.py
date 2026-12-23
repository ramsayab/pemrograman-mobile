from tests.conftest import daftar_dan_login


def test_skenario_satu_hari_modul_7(client, auth):
    data = [
        ("Kuliah pagi dan makan siang", "pengeluaran", 15000, 1, True),
        ("Pulang naik angkot", "pengeluaran", 10000, 2, True),
        ("Kerja freelance desain poster", "pemasukan", 50000, None, False),
        ("Belajar Flutter di perpustakaan", "tanpa", 0, None, False),
    ]
    for judul, tipe, nominal, kategori_id, selesai in data:
        res = client.post(
            "/kegiatan",
            headers=auth,
            json={
                "judul": judul,
                "tanggal": "2026-10-05",
                "tipe": tipe,
                "nominal": nominal,
                "kategori_id": kategori_id,
                "selesai": selesai,
            },
        )
        assert res.status_code == 201, res.text

    lap = client.get("/laporan/harian", headers=auth, params={"tanggal": "2026-10-05"}).json()
    assert lap["jumlah_kegiatan"] == 4
    assert lap["selesai"] == 2
    assert lap["tabungan"] == 25000
    assert lap["per_kategori"] == [
        {"kategori": "Makan", "total": 15000},
        {"kategori": "Transport", "total": 10000},
    ]


def test_laporan_rentang_dan_validasi(client, auth):
    client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Pemasukan hari 1",
            "tanggal": "2026-10-01",
            "tipe": "pemasukan",
            "nominal": 40000,
        },
    )
    res = client.get(
        "/laporan/rentang",
        headers=auth,
        params={"mulai": "2026-10-01", "sampai": "2026-10-03"},
    )
    assert res.status_code == 200
    harian = res.json()["harian"]
    assert len(harian) == 3
    assert harian[0]["tabungan"] == 40000
    assert harian[1]["tabungan"] == 0

    assert (
        client.get(
            "/laporan/rentang",
            headers=auth,
            params={"mulai": "2026-10-10", "sampai": "2026-10-01"},
        ).status_code
        == 400
    )
    assert (
        client.get(
            "/laporan/rentang",
            headers=auth,
            params={"mulai": "2026-01-01", "sampai": "2026-03-01"},
        ).status_code
        == 400
    )


def test_laporan_bulanan_dan_hari_target_tercapai(client, auth):
    # Target harian bawaan = 20000.
    # Hari 2026-09-01: tabungan 30000 (>= 20000, tercapai)
    # Hari 2026-09-02: tabungan 10000 (< 20000, tidak tercapai)
    # Hari 2026-09-03: tabungan 25000 (>= 20000, tercapai)
    entri = [
        ("Gaji part-time", "2026-09-01", "pemasukan", 50000, None, True),
        ("Makan siang", "2026-09-01", "pengeluaran", 20000, 1, True),
        ("Bonus kecil", "2026-09-02", "pemasukan", 10000, None, False),
        ("Freelance", "2026-09-03", "pemasukan", 25000, None, True),
    ]
    for judul, tanggal, tipe, nominal, kat_id, selesai in entri:
        res = client.post(
            "/kegiatan",
            headers=auth,
            json={
                "judul": judul,
                "tanggal": tanggal,
                "tipe": tipe,
                "nominal": nominal,
                "kategori_id": kat_id,
                "selesai": selesai,
            },
        )
        assert res.status_code == 201

    res = client.get(
        "/laporan/bulanan",
        headers=auth,
        params={"tahun": 2026, "bulan": 9},
    )
    assert res.status_code == 200
    data = res.json()
    assert data["tahun"] == 2026
    assert data["bulan"] == 9
    assert data["jumlah_kegiatan"] == 4
    assert data["selesai"] == 3
    assert data["pemasukan"] == 85000
    assert data["pengeluaran"] == 20000
    assert data["tabungan"] == 65000
    assert data["jumlah_hari"] == 30
    assert data["hari_target_tercapai"] == 2
    assert data["per_kategori"] == [{"kategori": "Makan", "total": 20000}]

    assert (
        client.get(
            "/laporan/bulanan", headers=auth, params={"tahun": 2026, "bulan": 13}
        ).status_code
        == 422
    )
    assert (
        client.get(
            "/laporan/bulanan", headers=auth, params={"tahun": 2026, "bulan": 0}
        ).status_code
        == 422
    )


def test_ekspor_csv_isi_header_isolasi_dan_validasi(client, auth):
    client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Sarapan pagi",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 12000,
            "kategori_id": 1,
            "selesai": True,
        },
    )
    auth_lain = daftar_dan_login(client, "lain@contoh.id")
    client.post(
        "/kegiatan",
        headers=auth_lain,
        json={
            "judul": "Rahasia orang lain",
            "tanggal": "2026-10-05",
            "tipe": "pemasukan",
            "nominal": 99000,
        },
    )

    res = client.get(
        "/laporan/ekspor.csv",
        headers=auth,
        params={"mulai": "2026-10-01", "sampai": "2026-10-31"},
    )
    assert res.status_code == 200
    assert "attachment" in res.headers["content-disposition"]
    assert res.headers["content-type"].startswith("text/csv")

    baris = res.text.strip().splitlines()
    assert baris[0] == "tanggal,judul,tipe,kategori,nominal,selesai"
    assert baris[1] == "2026-10-05,Sarapan pagi,pengeluaran,Makan,12000,ya"
    assert len(baris) == 2

    # Rentang > 366 hari ditolak 400.
    terlalu_panjang = client.get(
        "/laporan/ekspor.csv",
        headers=auth,
        params={"mulai": "2025-01-01", "sampai": "2026-12-31"},
    )
    assert terlalu_panjang.status_code == 400
