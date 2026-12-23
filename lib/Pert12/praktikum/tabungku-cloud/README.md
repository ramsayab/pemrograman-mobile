# Praktikum Flutter Pertemuan 12 — Dashboard Admin TabungKu (Laravel + Filament)

Implementasi modul Pertemuan 12 di folder `lib/Pert12-/praktikum/tabungku-cloud/`, membangun di atas hasil Pertemuan 11 (`backend` FastAPI + `mobile` Flutter) dengan penambahan normalisasi tabel `kategori`, API `/kategori`, chip kategori dinamis di Flutter, dan layanan dashboard admin (`admin/`) berbasis Laravel 13 + Filament 5.

## Menjalankan

1. Salin `.env.example` menjadi `.env` pada folder ini dan sesuaikan kredensial lokal (`ADMIN_APP_KEY`, `JWT_SECRET`, `MYSQL_*`, `ADMIN_*`).
2. Pastikan Docker Engine berjalan, lalu bangun dan nyalakan semua layanan:
   ```sh
   docker compose up -d --build
   ```
3. Isi data contoh (3 akun demo, 30 hari kegiatan, password `rahasia123`):
   ```sh
   docker compose exec api python -m scripts.seed_demo
   ```
4. Akses layanan:
   - Dashboard Admin (Filament): `http://localhost:8080/admin`
   - FastAPI Docs: `http://localhost:9000/docs`
   - Adminer: `http://localhost:8081`
5. Jalankan pengujian:
   - Mobile Flutter: dari `mobile/`, jalankan `flutter pub get`, `flutter analyze`, `flutter test`.
   - Backend FastAPI & migrasi Alembic:
     ```sh
     docker compose exec api sh -c 'alembic downgrade -1 && alembic upgrade head && alembic check'
     docker compose exec api pytest
     ```
   - Dashboard Admin (Laravel + Livewire Feature Test):
     ```sh
     docker compose exec admin php artisan test
     ```

## Ringkasan Pengerjaan

### Backend (`backend/`)
- `app/models.py`: Menambahkan model `Kategori` (`kategori`) dan mengganti kolom teks `Kegiatan.kategori` dengan foreign key `kategori_id` (`ON DELETE RESTRICT`) serta properti `nama_kategori`.
- `alembic/versions/0003_tabel_kategori.py`: Membuat tabel `kategori` beserta 5 data awal (`Makan`, `Transport`, `Belajar`, `Hiburan`, `Lainnya`), menambah `kategori_id`, memindahkan data lama dari kolom teks ke `kategori_id`, serta menyediakan `downgrade()` yang memulihkan kolom teks dari join.
- `app/schemas.py`: Menghapus `KATEGORI_PENGELUARAN`, memakai `kategori_id: int | None` pada `KegiatanBase`/`KegiatanPatch`, memvalidasi kategori wajib untuk `pengeluaran`, dan menambahkan `KategoriOut`.
- `app/routers/kegiatan.py`: Menambahkan `_cek_kategori()` pada `POST`, `PUT`, dan `PATCH` (menolak kategori tidak ditemukan/nonaktif untuk data baru, mengizinkan kategori nonaktif yang sudah dipakai kegiatan lama) serta `joinedload(Kegiatan.kategori)` pada `GET /kegiatan`.
- `app/routers/laporan.py`: Agregasi `per_kategori` memakai `JOIN` ke `Kategori`.
- `app/routers/kategori.py` & `app/main.py`: Endpoint `GET /kategori` untuk kategori aktif terurut `(urutan, nama)`.
- `scripts/seed_demo.py` & `tests/test_kategori_api.py`: Seeder demo 3 akun / 30 hari dan test API kategori.

### Mobile Flutter (`mobile/`)
- `lib/models/kategori.dart`: Model `Kategori` dan `kategoriBawaan` (id 1–5) untuk mode lokal SQLite.
- `lib/models/kegiatan.dart`: Menambah `kategoriId`, mengirim `kategori_id` pada `toJson()`, dan membaca `kategori_id` + `kategori` pada `fromJson()`.
- `lib/services/kategori_api.dart` & `lib/data/kegiatan_repository.dart`: Memanggil `GET /kategori` lewat `CacheClient(ApiClient())` dan menambahkan `daftarKategori()` pada kontrak repository.
- `lib/data/db_helper.dart`: Tetap menyimpan nama kategori di SQLite dan memetakan `kategoriId` dari `kategoriBawaan`.
- `lib/pages/form_kegiatan_page.dart`: Menampilkan `ChoiceChip` dinamis lewat `FutureBuilder<List<Kategori>>`, mempertahankan kategori nonaktif milik kegiatan lama, tombol coba lagi saat gagal, serta validasi `Pilih kategori pengeluaran`.
- `test/kategori_test.dart`, `test/kegiatan_api_test.dart`, `test/repository_test.dart`: Unit test dan widget test kategori dinamis.

### Dashboard Admin (`admin/`) & Compose (`docker-compose.yml`)
- `Dockerfile.base`, `admin/Dockerfile`, `admin/docker/start.sh`, `admin/.dockerignore`, `docker-compose.yml`: Layanan `admin` (FrankenPHP PHP 8.4 + Laravel 13 + Filament 5) di port `8080`, menunggu tabel Alembic `kategori`, menjalankan migrasi Laravel saja (`admins`, `sessions`, `cache`, `jobs`), seeding admin, dan `filament:upgrade`.
- `app/Models/Admin.php`, `config/auth.php`, `database/migrations/0001_01_01_000000_create_admins_table.php`, `database/seeders/DatabaseSeeder.php`: Login admin dipisahkan ke tabel `admins` (tidak bentrok dengan `users` milik FastAPI).
- `app/Models/Pengguna.php`, `app/Models/Kategori.php`, `app/Models/Kegiatan.php`: Model Eloquent dengan atribut Laravel 13 `#[Table]`, `#[Fillable]`, `#[Hidden]` tanpa migrasi Laravel.
- `app/Filament/Resources/Kategoris/KategoriResource.php`: CRUD lengkap, `reorderable('urutan')`, `ToggleColumn::make('aktif')`, `DeleteAction` disembunyikan jika kategori sudah dipakai, plus `BulkAction` nonaktifkan massal (Latihan 2).
- `app/Filament/Resources/Penggunas/PenggunaResource.php`: `canCreate()` false, tanpa `CreateAction`, pencarian nama & email, total nominal pengeluaran per pengguna, `ToggleColumn::make('aktif')`, `TernaryFilter` (Latihan 1).
- `app/Filament/Resources/Kegiatans/KegiatanResource.php`: Baca-saja dengan `ViewAction` (`infolist`), `DeleteAction`, serta filter `tipe`, `kategori` (`relationship`), `pengguna` (searchable), dan `rentang_tanggal` (dua `DatePicker` + indikator filter aktif) (Tugas).
- `app/Filament/Widgets/`: `StatsOverview` (pengguna aktif + pendaftar hari ini, kegiatan hari ini + selesai + sparkline 7 hari, pemasukan & pengeluaran hari ini format Rupiah), `PengeluaranKategoriChart` (donat dengan filter 7 / 30 / 365 hari), dan `ArusKasChart` (garis 14 hari terakhir dengan nilai 0 untuk hari kosong) (Tugas).
- `lang/id/validation.php`: Terjemahan pesan validasi `required`, `unique`, dan lainnya ke Bahasa Indonesia (Latihan 3).
- `tests/Feature/DashboardTest.php`: Smoke test dan Livewire feature test untuk widget, filter tabel Kegiatan (`filterTable`, `assertCanSeeTableRecords`), bulk action Kategori, dan pencarian email Pengguna.

---

## Jawaban Latihan Mandiri #4 & Pertanyaan Refleksi

### Latihan Mandiri #4: Mengapa `ToggleColumn` pada pengguna lebih tepat daripada tombol Hapus pengguna?
Menghapus baris di tabel `users` akan memicu `ON DELETE CASCADE` pada foreign key `kegiatan.user_id`, sehingga seluruh riwayat transaksi dan aktivitas pengguna ikut terhapus permanen (merusak jejak audit dan laporan historis). Dengan `ToggleColumn` pada kolom `aktif`, admin dapat memblokir akses akun secara instan sekaligus menjaga integritas data riwayat, dan dapat mengaktifkannya kembali kapan saja jika diperlukan.

### Pertanyaan Refleksi
1. **Apa yang akan terjadi bila Laravel juga memiliki migrasi untuk tabel `kegiatan`?**
   Saat `php artisan migrate` dijalankan, Laravel akan mencoba menjalankan `CREATE TABLE kegiatan` dan gagal dengan error SQL (`Table 'kegiatan' already exists`), atau menyebabkan *schema drift* karena kepemilikan skema ganda antara Alembic (FastAPI) dan migrasi Laravel.
2. **Mengapa hapus kategori diganti dengan menonaktifkan? Apa peran `ON DELETE RESTRICT`?**
   Kategori yang sudah terpakai pada transaksi lama harus tetap ada agar laporan historis dan tampilan kegiatan lama tidak kehilangan nama kategorinya. `ON DELETE RESTRICT` di level database menolak operasi `DELETE` pada baris `kategori` yang masih dirujuk oleh `kegiatan.kategori_id`, sehingga integritas referensial tetap terjaga meskipun ada percobaan hapus langsung ke database. Menonaktifkan (`aktif = false`) hanya menyembunyikan kategori dari daftar pilihan baru (`GET /kategori`) tanpa merusak data lama.
3. **Jelaskan masalah N+1 query dan bagaimana `joinedload` (SQLAlchemy) maupun relasi Eloquent mengatasinya.**
   Masalah N+1 terjadi ketika 1 query mengambil `N` baris `kegiatan`, lalu untuk setiap baris dijalankan 1 query tambahan untuk membaca `kategori.nama` (total `N + 1` query). Pada FastAPI, `.options(joinedload(Kegiatan.kategori))` di `backend/app/routers/kegiatan.py` melakukan `LEFT OUTER JOIN` dalam 1 query sehingga relasi `kategori` langsung terisi. Di Laravel/Filament, eager loading relasi (`with('kategori')` / kolom `kategori.nama` pada Filament table) juga memuat relasi induk secara batch (`WHERE id IN (...)`) alih-alih query per baris.
4. **Admin menonaktifkan akun, tetapi pengguna masih memegang access token yang berlaku 15 menit. Apakah pengguna itu masih bisa mengakses data? Tunjukkan baris kode yang menjawabnya.**
   **Tidak bisa.** Meskipun JWT access token belum kedaluwarsa, setiap endpoint terproteksi melewati dependency `get_current_user` di `backend/app/deps.py` (baris 32–39) yang selalu memeriksa status `user.aktif` langsung ke database:
   ```python
   user = db.get(User, user_id)
   if user is None:
       raise gagal
   if not user.aktif:
       raise HTTPException(
           status_code=status.HTTP_403_FORBIDDEN,
           detail="Akun dinonaktifkan oleh admin",
       )
   ```
   Karena itu request langsung ditolak dengan status `403 Forbidden` saat itu juga tanpa menunggu token kedaluwarsa.
5. **Bandingkan usaha membuat halaman CRUD kategori di Filament dengan membuat layar CRUD di Flutter.**
   Di Filament (`KategoriResource`), definisi form (`TextInput`, `Toggle`), tabel (`TextColumn`, `ToggleColumn`, `reorderable`, pencarian, sorting, hitung relasi), serta modal tambah/ubah/hapus cukup dideklarasikan secara ringkas dalam satu kelas PHP (~80 baris) tanpa menulis HTML/CSS, state management, atau endpoint tambahan. Sebaliknya, di Flutter kita perlu menyiapkan model Dart (`Kategori`), layanan HTTP + cache (`KategoriApi`), kontrak repository (`KegiatanRepository`), serta widget stateful/stateless, `FutureBuilder`, manajemen loading/error/retry, validasi form, dan widget test secara manual.
