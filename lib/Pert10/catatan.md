# Catatan Pertemuan 10: Autentikasi dan Refresh Token

## Konsep yang dipelajari

- **Autentikasi dan otorisasi:** autentikasi memeriksa identitas pengguna saat login; otorisasi membatasi data dan endpoint yang boleh diakses pengguna.
- **Hash password:** password tidak disimpan sebagai teks biasa. Backend menyimpan hasil hash dan memverifikasi password saat login.
- **JWT access dan refresh token:** access token dipakai untuk mengakses API dan berlaku singkat. Refresh token dipakai untuk memperoleh pasangan token baru ketika access token kedaluwarsa.
- **Isolasi data per pengguna:** setiap kegiatan terhubung ke `user_id`; pengguna hanya dapat melihat dan mengubah datanya sendiri.
- **Penyimpanan sesi aman:** Flutter menyimpan token di `flutter_secure_storage`, memuat sesi saat aplikasi dibuka, dan menghapusnya saat logout atau refresh ditolak.
- **Migrasi database:** Alembic mengelola perubahan skema, seperti tabel pengguna dan relasi pengguna dengan kegiatan.

## Fungsi dan metode yang digunakan

- Backend `hash_password()` dan `cek_password()` membuat serta memeriksa hash password.
- `buat_access_token()`, `buat_refresh_token()`, dan `baca_token()` membuat dan memvalidasi JWT. Klaim `sub`, `jenis`, `iat`, dan `exp` menyimpan identitas, tipe, waktu terbit, dan masa berlaku token.
- Endpoint FastAPI `register()`, `login()`, `refresh()`, `profil_saya()`, dan `ganti_password()` menangani pendaftaran, login, pembaruan token, profil, dan penggantian password.
- Dependency `get_current_user()` membaca Bearer token, memastikan token adalah access token, lalu memeriksa pengguna aktif.
- Flutter `muatSesi()`, `simpanSesi()`, `perbaruiToken()`, dan `hapusSesi()` mengelola sesi dan token.
- `ApiClient.send()` menambahkan header Bearer. Jika mendapat `401`, `_refreshBersama()` meminta token baru dan request dicoba ulang sekali. Beberapa request bersamaan menggunakan satu proses refresh.
- Tes dengan `MockClient` menguji refresh berhasil atau ditolak, gangguan jaringan, dan request serentak tanpa perlu menghubungi server sungguhan.

## Alur singkat

Pengguna login → API mengirim access dan refresh token → Flutter menyimpannya secara aman → request API memakai access token → jika kedaluwarsa, Flutter meminta token baru → jika refresh tidak valid, sesi dihapus dan pengguna perlu login kembali.
