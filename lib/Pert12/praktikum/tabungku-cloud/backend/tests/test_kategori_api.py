from datetime import date

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app
from app.models import Kategori, Kegiatan, Tipe, User
from app.security import buat_access_token, hash_password


@pytest.fixture()
def db_session():
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(bind=engine)
    TestingSession = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    db = TestingSession()
    try:
        for i, nama in enumerate(["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"], start=1):
            db.add(Kategori(nama=nama, urutan=i, aktif=True))
        db.add(Kategori(nama="Nonaktif", urutan=6, aktif=False))
        db.add(
            User(
                nama="Budi",
                email="budi@tabungku.test",
                password_hash=hash_password("rahasia123"),
                aktif=True,
            )
        )
        db.commit()
        yield db
    finally:
        db.close()
        Base.metadata.drop_all(bind=engine)


@pytest.fixture()
def client(db_session):
    def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


def _auth_header(user_id: int = 1) -> dict[str, str]:
    return {"Authorization": f"Bearer {buat_access_token(user_id)}"}


def test_daftar_kategori_hanya_aktif_terurut(client: TestClient):
    res = client.get("/kategori", headers=_auth_header())
    assert res.status_code == 200
    data = res.json()
    assert [item["nama"] for item in data] == [
        "Makan",
        "Transport",
        "Belajar",
        "Hiburan",
        "Lainnya",
    ]


def test_post_pengeluaran_tanpa_kategori_dan_kategori_tidak_ada_ditolak(client: TestClient):
    res_kosong = client.post(
        "/kegiatan",
        headers=_auth_header(),
        json={
            "judul": "Beli kopi",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 15000,
        },
    )
    assert res_kosong.status_code == 422

    res_99 = client.post(
        "/kegiatan",
        headers=_auth_header(),
        json={
            "judul": "Beli kopi",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 15000,
            "kategori_id": 99,
        },
    )
    assert res_99.status_code == 422

    res_nonaktif = client.post(
        "/kegiatan",
        headers=_auth_header(),
        json={
            "judul": "Beli kopi",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 15000,
            "kategori_id": 6,
        },
    )
    assert res_nonaktif.status_code == 422


def test_kegiatan_lama_dengan_kategori_nonaktif_tetap_bisa_diubah_dan_laporan_join(
    client: TestClient, db_session
):
    lama = Kegiatan(
        judul="Langganan lama",
        tanggal=date(2026, 10, 6),
        selesai=False,
        tipe=Tipe.pengeluaran,
        nominal=25000,
        kategori_id=6,
        user_id=1,
    )
    db_session.add(lama)
    db_session.commit()
    db_session.refresh(lama)

    res_get = client.get("/kegiatan", headers=_auth_header())
    assert res_get.status_code == 200
    assert res_get.json()[0]["kategori"] == "Nonaktif"
    assert res_get.json()[0]["kategori_id"] == 6

    res_put = client.put(
        f"/kegiatan/{lama.id}",
        headers=_auth_header(),
        json={
            "judul": "Langganan lama diperbarui",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 30000,
            "kategori_id": 6,
        },
    )
    assert res_put.status_code == 200
    assert res_put.json()["kategori"] == "Nonaktif"

    res_laporan = client.get(
        "/laporan/harian?tanggal=2026-10-06", headers=_auth_header()
    )
    assert res_laporan.status_code == 200
    assert res_laporan.json()["per_kategori"] == [
        {"kategori": "Nonaktif", "total": 30000}
    ]
