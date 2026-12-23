"""Seed data demo untuk menguji API dan dashboard Filament.

Jalankan: python -m scripts.seed_demo
"""

from datetime import date, timedelta
import random

from sqlalchemy import func, select

from app.database import SessionLocal
from app.models import Kategori, Kegiatan, Pengumuman, Tipe, User
from app.security import hash_password

AKUN_DEMO = [
    ("Budi Santoso", "budi@tabungku.test", 25000),
    ("Siti Rahmawati", "siti@tabungku.test", 30000),
    ("Andi Wijaya", "andi@tabungku.test", 20000),
]

CONTOH_PENGELUARAN = {
    "Makan": [("Sarapan nasi uduk", 15000), ("Makan siang warteg", 22000), ("Kopi sore", 18000)],
    "Transport": [("Ongkos ojek kampus", 14000), ("Isi bensin motor", 25000), ("Tiket bus kota", 7000)],
    "Belajar": [("Fotokopi modul", 12000), ("Beli buku catatan", 28000), ("Kuota belajar", 35000)],
    "Hiburan": [("Nonton bioskop", 45000), ("Langganan musik", 29000), ("Main game bareng", 20000)],
    "Lainnya": [("Sabun & perlengkapan", 23000), ("Pulsa telepon", 15000), ("Donasi sosial", 10000)],
}

CONTOH_PEMASUKAN = [
    ("Uang saku mingguan", 150000),
    ("Freelance desain", 250000),
    ("Bonus tugas asisten", 100000),
]

CONTOH_TANPA = [
    "Review catatan kuliah",
    "Olahraga pagi",
    "Rapikan meja belajar",
]


def seed() -> None:
    rng = random.Random(42)
    hari_ini = date.today()
    with SessionLocal() as db:
        kategori_map = {
            kat.nama: kat.id for kat in db.scalars(select(Kategori)).all()
        }
        if not kategori_map:
            raise RuntimeError("Tabel kategori kosong. Jalankan alembic upgrade head terlebih dahulu.")

        password_hash = hash_password("rahasia123")
        for nama, email, target in AKUN_DEMO:
            user = db.scalar(select(User).where(User.email == email))
            if user is None:
                user = User(
                    nama=nama,
                    email=email,
                    password_hash=password_hash,
                    target_harian=target,
                    aktif=True,
                )
                db.add(user)
                db.flush()

            sudah_ada = db.scalar(
                select(func.count(Kegiatan.id)).where(Kegiatan.user_id == user.id)
            ) or 0
            if sudah_ada > 0:
                continue

            for selisih in range(30):
                tgl = hari_ini - timedelta(days=selisih)
                # 1-2 pengeluaran tiap hari
                for _ in range(rng.randint(1, 2)):
                    kat_nama = rng.choice(list(CONTOH_PENGELUARAN.keys()))
                    kat_id = kategori_map.get(kat_nama) or next(iter(kategori_map.values()))
                    judul, nominal = rng.choice(CONTOH_PENGELUARAN[kat_nama])
                    db.add(
                        Kegiatan(
                            judul=judul,
                            tanggal=tgl,
                            selesai=rng.random() < 0.75,
                            tipe=Tipe.pengeluaran,
                            nominal=nominal,
                            kategori_id=kat_id,
                            user_id=user.id,
                        )
                    )
                # Pemasukan setiap beberapa hari dan pada hari ini
                if selisih % 5 == 0:
                    judul, nominal = rng.choice(CONTOH_PEMASUKAN)
                    db.add(
                        Kegiatan(
                            judul=judul,
                            tanggal=tgl,
                            selesai=True,
                            tipe=Tipe.pemasukan,
                            nominal=nominal,
                            kategori_id=None,
                            user_id=user.id,
                        )
                    )
                # Kegiatan tanpa transaksi
                if selisih % 2 == 0:
                    db.add(
                        Kegiatan(
                            judul=rng.choice(CONTOH_TANPA),
                            tanggal=tgl,
                            selesai=rng.random() < 0.6,
                            tipe=Tipe.tanpa,
                            nominal=0,
                            kategori_id=None,
                            user_id=user.id,
                        )
                    )

        if db.scalar(select(func.count(Pengumuman.id))) == 0:
            db.add_all([
                Pengumuman(
                    judul="Pemeliharaan Server Minggu Malam",
                    isi="Layanan sinkronisasi cloud akan diperbarui pukul 23.00–23.30 WIB. Mode offline tetap dapat digunakan.",
                    penting=True,
                    mulai_tayang=hari_ini - timedelta(days=1),
                    selesai_tayang=hari_ini + timedelta(days=7),
                    aktif=True,
                ),
                Pengumuman(
                    judul="Tips Menabung Akhir Tahun",
                    isi="Gunakan fitur laporan bulanan untuk memantau pencapaian target tabungan harian Anda.",
                    penting=False,
                    mulai_tayang=hari_ini + timedelta(days=5),
                    selesai_tayang=hari_ini + timedelta(days=20),
                    aktif=True,
                ),
                Pengumuman(
                    judul="Selamat Datang di TabungKu Cloud",
                    isi="Terima kasih telah memperbarui aplikasi ke versi produksi terbaru.",
                    penting=False,
                    mulai_tayang=hari_ini - timedelta(days=20),
                    selesai_tayang=hari_ini - timedelta(days=5),
                    aktif=True,
                ),
            ])

        db.commit()
        print("Seed demo selesai: 3 akun (password: rahasia123), data 30 hari, dan 3 pengumuman.")


if __name__ == "__main__":
    seed()
