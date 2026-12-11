# TabungKu Mobile: Integrasi REST API dengan Token

Aplikasi Flutter TabungKu terhubung ke backend FastAPI melalui REST API yang menggunakan autentikasi JWT. Data kegiatan dan laporan disimpan per akun pengguna.

## Struktur proyek

```text
tabungku_layout/
├── flutter/                     # Aplikasi Flutter
│   ├── lib/                     # UI, state, navigasi, dan layanan API
│   └── docs/screenshot_demo/    # Bukti tangkapan layar aplikasi
├── backend/                     # API FastAPI dan migrasi Alembic
├── docker-compose.yml           # API, MySQL, dan Adminer
├── .env.example                 # Contoh konfigurasi backend
└── docs/laporan.md              # Laporan singkat proyek
```

## Ruang lingkup

- Login dan penyimpanan token; request terlindungi memakai access token JWT.
- Mengambil, menampilkan, menambah, mengubah, dan menghapus kegiatan melalui API.
- Menampilkan laporan kegiatan dan transaksi.
- Menangani jaringan terputus, token kedaluwarsa/ditolak, dan respons server gagal.
- Mengelola state dan navigasi menggunakan GetX.
- Fitur admin Laravel Filament dan deployment produksi berada di luar ruang lingkup.

## Menjalankan backend

Pastikan Docker Desktop aktif. Buka **Command Prompt (CMD)** di folder `lib/tabungku_layout`:

```cmd
copy .env.example .env
notepad .env
```

Ganti `JWT_SECRET` pada `.env` dengan string acak minimal 32 karakter. Kemudian jalankan API dan MySQL:

```cmd
docker compose up -d --build
docker compose ps
```

Pastikan layanan `api` dan `mysql` berstatus berjalan. API tersedia di `http://localhost:9000`, dokumentasinya di `http://localhost:9000/docs`, dan Adminer di `http://localhost:8081`.

Untuk memeriksa backend:

```cmd
curl.exe http://localhost:9000/health
```

Respons sehat berisi `"status":"ok"` dan `"database":"ok"`. Untuk menghentikan backend:

```cmd
docker compose down
```

## Menjalankan aplikasi Flutter

Buka terminal kedua di `lib/tabungku_layout/flutter`, pastikan Android Emulator aktif, lalu jalankan:

```cmd
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:9000
```

Alamat `10.0.2.2` digunakan Android Emulator untuk mengakses komputer host. Untuk HP fisik, gunakan IP komputer yang menjalankan Docker pada jaringan yang sama, misalnya:

```cmd
flutter run --dart-define=API_URL=http://192.168.1.10:9000
```

Ganti IP contoh dengan alamat komputer yang benar. Jangan gunakan `localhost` atau `10.0.2.2` dari HP fisik. Untuk Flutter desktop gunakan `http://localhost:9000`. Izin HTTP tanpa TLS hanya untuk pengembangan lokal; distribusi produksi harus menggunakan HTTPS.

Jika aplikasi menampilkan **Tidak dapat terhubung ke server**, periksa `docker compose ps`, buka halaman **Status server** di aplikasi, lalu pastikan alamat API sesuai jenis perangkat.

## Endpoint utama

| Metode | Endpoint | Kegunaan |
| --- | --- | --- |
| `POST` | `/auth/register` | Membuat akun |
| `POST` | `/auth/login` | Login dan memperoleh access/refresh token |
| `POST` | `/auth/refresh` | Memperbarui pasangan token |
| `GET`, `PATCH` | `/users/me` | Membaca profil dan mengubah target harian |
| `GET`, `POST` | `/kegiatan` | Membaca dan menambah kegiatan |
| `GET`, `PUT`, `PATCH`, `DELETE` | `/kegiatan/{id}` | Membaca dan mengelola kegiatan |
| `GET` | `/laporan/harian`, `/laporan/rentang` | Mengambil laporan |
| `GET` | `/health` | Memeriksa API dan MySQL |

Request terlindungi mengirim `Authorization: Bearer <access_token>`. Jika access token ditolak, aplikasi mencoba refresh satu kali dan mengulang request. Jika refresh ditolak, sesi dihapus dan pengguna diminta login kembali. Cache GET dipisahkan per akun untuk menampilkan data terakhir saat offline; perubahan data memerlukan koneksi.

## Tahapan pengerjaan

1. Membangun UI dasar Flutter dan navigasi/state GetX (Sub-CPMK-1.1 dan 1.2).
2. Menghubungkan endpoint login dan menyimpan token.
3. Mengambil, menampilkan, dan menambah/mengubah data melalui API (Sub-CPMK-2.1).
4. Menangani galat jaringan dan token kedaluwarsa serta menyiapkan dokumentasi (Sub-CPMK-2.2).

## Screenshot demo

Screenshot demonstrasi tersimpan di [`flutter/docs/screenshot_demo/`](flutter/docs/screenshot_demo/). Gambar-gambar ini menunjukkan alur login/daftar, data kegiatan, laporan, pengaturan, dan contoh login gagal.

**Login**

![Halaman login](flutter/docs/screenshot_demo/image.png)

**Pendaftaran**

![Form pendaftaran](<flutter/docs/screenshot_demo/image copy.png>)

**Beranda**

![Beranda dan data kegiatan](<flutter/docs/screenshot_demo/image copy 2.png>)

**Tambah kegiatan**

![Form tambah kegiatan](<flutter/docs/screenshot_demo/image copy 3.png>)

**Laporan**

![Halaman laporan](<flutter/docs/screenshot_demo/image copy 4.png>)

**Pengaturan**

![Pengaturan akun dan alamat API](<flutter/docs/screenshot_demo/image copy 5.png>)

**Penanganan login gagal**

![Pesan kredensial salah](<flutter/docs/screenshot_demo/image copy 6.png>)

## Rubrik penilaian

| Aspek | Sub-CPMK | Bobot |
| --- | --- | ---: |
| Tata letak antarmuka | 1.1 | 15% |
| Pengelolaan state dan navigasi | 1.2 | 20% |
| Pengambilan dan penampilan data API | 2.1 | 30% |
| Autentikasi token dan penanganan galat jaringan | 2.2 | 35% |

## Deliverable dan pengumpulan

1. Repositori kode Flutter yang berjalan dan terhubung ke API.
2. README berisi cara menjalankan aplikasi, konfigurasi base URL API, endpoint, dan alur autentikasi.
3. Laporan singkat maksimal 4 halaman berisi rancangan layout, diagram alur state/navigasi, endpoint, dan hasil pengujian skenario galat: [docs/laporan.md](docs/laporan.md).
4. Rekaman layar atau demonstrasi langsung yang menunjukkan login sampai data tampil serta penanganan galat. Screenshot pada folder demo membantu dokumentasi, tetapi tidak menggantikan rekaman/demo yang diminta.

Kumpulkan tautan repositori (publik atau beri akses kepada dosen), README, laporan, dan tautan rekaman demonstrasi sesuai jadwal proyek akhir Pertemuan 14.

## Validasi

Jalankan dari folder `flutter/`:

```cmd
flutter analyze
flutter test
flutter build apk --debug
```

Hasil pemeriksaan proyek: 27 tes lulus, APK debug berhasil dibuat, dan analyzer tidak menemukan error atau warning. Flutter terpasang masih melaporkan info deprecation pada API Material.

