from app.models import User


def test_register_dan_email_ganda_serta_password_lemah(client):
    res = client.post(
        "/auth/register",
        json={"nama": "Siti", "email": "Siti@Contoh.ID", "password": "rahasia123"},
    )
    assert res.status_code == 201
    assert res.json()["email"] == "siti@contoh.id"

    duplikat = client.post(
        "/auth/register",
        json={"nama": "Siti 2", "email": "siti@contoh.id", "password": "rahasia123"},
    )
    assert duplikat.status_code == 409

    pendek = client.post(
        "/auth/register",
        json={"nama": "Andi", "email": "andi@contoh.id", "password": "abc12"},
    )
    assert pendek.status_code == 422

    tanpa_angka = client.post(
        "/auth/register",
        json={"nama": "Andi", "email": "andi@contoh.id", "password": "tanpaangka"},
    )
    assert tanpa_angka.status_code == 422


def test_login_salah_dan_tanpa_token(client):
    client.post(
        "/auth/register",
        json={"nama": "Budi", "email": "budi@contoh.id", "password": "rahasia123"},
    )
    gagal = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "salahpassword"},
    )
    assert gagal.status_code == 401

    tanpa_token = client.get("/users/me")
    assert tanpa_token.status_code == 401


def test_refresh_token_dan_ubah_target(client, auth):
    login = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "rahasia123"},
    ).json()

    refreshed = client.post(
        "/auth/refresh",
        json={"refresh_token": login["refresh_token"]},
    )
    assert refreshed.status_code == 200
    assert "access_token" in refreshed.json()

    ditolak = client.post("/auth/refresh", json={"refresh_token": "token-palsu"})
    assert ditolak.status_code == 401

    ubah = client.patch(
        "/users/me",
        headers=auth,
        json={"nama": "Budi Santoso", "target_harian": 50000},
    )
    assert ubah.status_code == 200
    assert ubah.json()["nama"] == "Budi Santoso"
    assert ubah.json()["target_harian"] == 50000

    di_luar_batas = client.patch(
        "/users/me",
        headers=auth,
        json={"target_harian": 10_000_001},
    )
    assert di_luar_batas.status_code == 422


def test_akun_nonaktif_ditolak_403_saat_login_dan_request(client, db_session, auth):
    with db_session() as db:
        user = db.query(User).filter(User.email == "budi@contoh.id").one()
        user.aktif = False
        db.commit()

    # Access token yang masih berlaku harus langsung ditolak 403.
    res_me = client.get("/users/me", headers=auth)
    assert res_me.status_code == 403

    res_login = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "rahasia123"},
    )
    assert res_login.status_code == 403


def test_ganti_password(client, auth):
    salah = client.post(
        "/auth/ganti-password",
        headers=auth,
        json={"password_lama": "keliru123", "password_baru": "barulagi123"},
    )
    assert salah.status_code == 400

    ok = client.post(
        "/auth/ganti-password",
        headers=auth,
        json={"password_lama": "rahasia123", "password_baru": "barulagi123"},
    )
    assert ok.status_code == 200

    login_baru = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "barulagi123"},
    )
    assert login_baru.status_code == 200
