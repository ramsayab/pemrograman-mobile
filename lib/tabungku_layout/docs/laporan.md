# Laporan Proyek TabungKu Mobile

**Integrasi REST API terautentikasi token**  
Mata kuliah: TI505 Pemrograman Mobile - Pertemuan 14  
Sub-CPMK: 1.1, 1.2, 2.1, dan 2.2

## 1. Latar belakang dan tujuan

Aplikasi Flutter TabungKu terhubung ke backend FastAPI. Login memperoleh JWT, sedangkan kegiatan dan laporan diambil berdasarkan akun yang masuk. Tujuan proyek adalah membangun antarmuka Flutter, mengelola state dan navigasi dengan GetX, mengintegrasikan REST API, serta menangani token dan kondisi jaringan.

## 2. Rancangan antarmuka dan alur state

Aplikasi terdiri dari halaman login/daftar, beranda, laporan, pengaturan, status server, dan formulir kegiatan. Beranda menampilkan ringkasan harian, pencarian, dan daftar kegiatan. Laporan menampilkan pemasukan/pengeluaran, kategori, serta tren tujuh hari. Widget utama: `Scaffold`, `AppBar`, `NavigationBar`, `Card`, `ListView`, dan form responsif.

```text
Mulai -> muat base URL dan sesi aman -> belum login? -> Login/Daftar
                              |                         | login berhasil
                              +------- sesi ada --------+
                                        |
                                Shell GetX (RxInt/Obx)
                              /         |          \
                         Beranda     Laporan    Pengaturan
                              \         /
                             Repository API
                                  |
                         Cache per akun pengguna
                                  |
                         GetX memperbarui state

API 401 -> refresh token -> ulang request
                       -> refresh ditolak -> hapus sesi -> Login
Jaringan gagal -> baca cache GET -> tampilkan status offline
```

State sesi (`Rxn<Pengguna>`), offline (`Rxn<DateTime>`), pembaruan data (`RxInt`), dan tab (`RxInt`) memakai GetX. Worker `ever` memuat ulang halaman sesudah mutasi sukses. Navigasi memakai `Get.toNamed`, `Get.offAllNamed`, `Get.to`, dan `Get.back`.

## 3. Endpoint dan autentikasi

| Metode dan endpoint | Fungsi |
| --- | --- |
| `POST /auth/register` | Membuat akun |
| `POST /auth/login` | Login email/password; menerima access dan refresh token |
| `POST /auth/refresh` | Memperbarui pasangan token |
| `GET /users/me`, `PATCH /users/me` | Membaca profil dan memperbarui target |
| `GET/POST /kegiatan`, `GET/PUT/PATCH/DELETE /kegiatan/{id}` | Membaca dan mengelola kegiatan |
| `GET /laporan/harian`, `GET /laporan/rentang` | Mengambil laporan |
| `GET /health` | Memeriksa API dan MySQL |

Token disimpan menggunakan `flutter_secure_storage`; access token dikirim melalui `Authorization: Bearer ...`. Respons `401` memicu satu kali refresh dan pengulangan request. Jika refresh ditolak, sesi lokal dihapus. Cache GET dipisahkan per akun.

## 4. Pengujian dan hasil

| Skenario | Hasil yang diperiksa |
| --- | --- |
| Kredensial salah | Login ditolak dan sesi tidak tersimpan. |
| Access token kedaluwarsa | Refresh dilakukan satu kali dan request diulang. |
| Refresh token ditolak | Sesi dibersihkan dan aplikasi kembali ke login. |
| Jaringan/server gagal | GET memakai cache akun jika tersedia; mutasi menampilkan galat. |
| Respons validasi/server gagal | Detail respons API tampil sebagai pesan yang mudah dibaca. |

Suite `flutter test --no-pub` lulus dengan **27 tes**, meliputi autentikasi, refresh token, endpoint kegiatan/laporan, cache offline per akun, dan widget. `flutter analyze --no-pub` tidak menemukan error atau warning; hanya terdapat info deprecation API Material dari Flutter terpasang. Build APK debug berhasil. Setelah format `backend/start.sh` diperbaiki, kontainer API dan MySQL berjalan dan `/health` merespons HTTP 200 dengan status database `ok`. Demo langsung/rekaman layar tetap perlu dibuat saat emulator atau HP tersedia.

