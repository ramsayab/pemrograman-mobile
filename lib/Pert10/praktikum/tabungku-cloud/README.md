# Praktikum Pertemuan 10

## Sebelum menjalankan

Salin `.env.example` menjadi `.env`. Pakai kembali nilai `MYSQL_ROOT_PASSWORD`, `MYSQL_DATABASE`, `MYSQL_USER`, dan `MYSQL_PASSWORD` yang dipakai pada Pertemuan 9 karena Compose menggunakan volume database yang sama. Ganti `JWT_SECRET` dengan kunci acak minimal 32 karakter.

**Migrasi 0002 menghapus seluruh baris kegiatan lama** sebelum menambahkan `user_id` wajib. Itu memang langkah praktikum untuk membuang data uji tanpa pemilik. Simpan bukti/data Pertemuan 9 terlebih dahulu bila masih diperlukan.

## Menjalankan backend

Dari folder ini jalankan:

```powershell
docker compose up -d --build
docker compose ps
docker compose exec api alembic current
```

Swagger: `http://localhost:9000/docs`. Migrasi terakhir seharusnya `0002 (head)`. Uji endpoint register, login, `/users/me`, dan isolasi kegiatan menggunakan dua akun uji.

## Menjalankan Flutter

Dari folder `mobile`:

```powershell
flutter pub get
flutter test
flutter run --dart-define=API_URL=http://10.0.2.2:9000
```

Alamat bawaan `10.0.2.2` untuk emulator Android. Buat akun lewat aplikasi, tutup dan buka lagi untuk memeriksa sesi tersimpan, lalu uji tombol Keluar. Token disimpan dengan `flutter_secure_storage`.

