# Catatan Pertemuan 11: Integrasi Flutter dengan API (Repository Pattern dan Mode Offline)

## Konsep yang dipelajari

- **Repository Pattern:** memisahkan lapisan antarmuka (UI) dari detail sumber data. Halaman (`BerandaPage`, `LaporanPage`, `FormKegiatanPage`) hanya memanggil kontrak abstrak `KegiatanRepository`, tanpa mengetahui apakah data berasal dari HTTP REST API (`ApiKegiatanRepository`) atau database lokal SQLite (`SqliteKegiatanRepository`).
- **Pertukaran sumber data tanpa ubah UI:** mode penyimpanan dipilih saat kompilasi/menjalankan aplikasi melalui `--dart-define=MODE_DATA=lokal` (SQLite) atau bawaan `api` (FastAPI).
- **Penanganan tiga keadaan jaringan & ketahanan form:** berbeda dari SQLite, request jaringan dapat lambat atau gagal. UI menangani keadaan *loading* (termasuk `LinearProgressIndicator` tipis saat muat ulang dan `RefreshIndicator` *pull-to-refresh*), *galat* (`GalatView` dengan tombol **Coba lagi**), dan *data*. Saat simpan form gagal, `FormKegiatanPage` menampilkan `SnackBar` tanpa menutup halaman agar isian pengguna tidak hilang, serta menonaktifkan tombol selama `_menyimpan` bernilai `true` untuk mencegah pengiriman ganda.
- **Request paralel & *optimistic update*:** `Future.wait` mengirim beberapa request independen secara bersamaan (misalnya daftar kegiatan + ringkasan harian, atau laporan harian + rentang 7 hari) sehingga waktu muat lebih singkat dibanding berurutan. Pada centang selesai, tampilan diperbarui lebih dulu secara optimistis lalu dikembalikan bila `PATCH` gagal.
- **Sinkronisasi target akun di server:** target tabungan harian dipindahkan dari penyimpanan perangkat ke kolom `users.target_harian` di server melalui `PATCH /users/me` agar konsisten lintas perangkat.
- **Mode offline *network-first* & isolasi cache per akun:** respons `GET 200` disimpan ke SQLite cache (`tabungku_cache.db`) dengan kunci `<userId>|<url>`. Bila jaringan terputus, aplikasi menyajikan data cache terakhir dan menampilkan banner *offline* beserta jam pembaruan terakhir. Cache tidak dipakai lintas akun dan dihapus saat logout.
- **Pengujian widget dengan *Fake Repository*:** karena variabel global `repo` dapat diganti, widget `BerandaPage` dapat diuji memakai `FakeRepository` tanpa server maupun plugin native SQLite.

## Fungsi dan kelas baru yang digunakan

- **Kontrak & implementasi data (`lib/data/kegiatan_repository.dart`):**
  - `versiData` (`ValueNotifier<int>`): dinaikkan hanya setelah operasi tulis (`tambah`, `ubah`, `setSelesai`, `hapus`) berhasil agar halaman pendengar memuat ulang data.
  - `KegiatanRepository` (kelas abstrak) beserta `ApiKegiatanRepository` dan `SqliteKegiatanRepository`: menyediakan metode `pada(tanggal, {q})`, `ringkasan(tanggal)`, `laporanHarian(tanggal)`, `rentang(mulai, sampai)`, `tambah(k)`, `ubah(k)`, `setSelesai(k, selesai)`, dan `hapus(id)`.
  - `modeData` (`String.fromEnvironment('MODE_DATA', defaultValue: 'api')` di `api_config.dart`): memilih implementasi aktif pada variabel `repo`.
- **Komponen galat (`lib/widgets/galat_view.dart`):**
  - `GalatView`: menampilkan pesan server dari `ApiException` atau pesan gagal koneksi jaringan beserta tombol `Coba lagi`.
  - `tampilkanGalat(context, e)`: menampilkan pesan galat ringkas pada `SnackBar` untuk aksi tulis/hapus.
- **Halaman UI & optimasi (`lib/pages/`):**
  - `Future.wait([...])` pada `_ambil()` di `BerandaPage` dan `LaporanPage`, ditambah pengukuran `Stopwatch` di `LaporanPage` untuk membandingkan waktu eksekusi paralel vs berurutan.
  - `_tarikSegarkan()` dengan `RefreshIndicator` dan `AlwaysScrollableScrollPhysics()` agar daftar tetap bisa ditarik walau item sedikit.
  - `_centangOptimistis(Kegiatan k)` di `BerandaPage`: memperbarui status centang di layar secara instan sebelum mengirim `repo.setSelesai()`, lalu melakukan *rollback* jika gagal.
  - Pencarian judul dengan `Timer` *debounce* 350 ms di `BerandaPage` yang meneruskan parameter query `q` ke `repo.pada(tanggal, q: _query)`.
- **Target tabungan di server (Tugas a):**
  - Backend FastAPI: skema `UserUpdate` (`nama` dan `target_harian` opsional dengan batas `0–10.000.000`) serta endpoint `PATCH /users/me` (`ubah_profil()` di `app/routers/auth.py`).
  - Flutter: `AuthApi.ubahTarget(int target)` mengirim `PATCH /users/me`, memperbarui data profil di `penyimpanToken` dan `pengguna.value`; `_simpanTarget()` pada `Slider` di `PengaturanPage` menyimpan ke server dan mengembalikan nilai bila gagal.
- **Cache offline *network-first* (Tugas b):**
  - `CacheStore`, `SqliteCacheStore` (`tabungku_cache.db`), dan `MemoryCacheStore` (`lib/data/cache_store.dart`): antarmuka dan penyimpanan cache `baca(kunci)`, `tulis(kunci, isi, waktu)`, serta `hapusSemua()`.
  - `CacheClient` (`lib/services/cache_client.dart`): membungkus `ApiClient` (`http.BaseClient`), menyimpan respons `GET 200` dengan kunci `$userId|$url`, menyajikan cache saat terjadi *exception* jaringan, dan mengisi `statusOffline` (`ValueNotifier<DateTime?>` di `lib/state/offline_state.dart`).
  - `hapusSesi()` (`lib/state/sesi.dart`): kini turut memanggil `cacheStore.hapusSemua()` dan mengosongkan `statusOffline` saat pengguna keluar.
  - Banner offline pada `ShellPage` (`lib/main.dart`): mendengarkan `statusOffline` menggunakan `ValueListenableBuilder<DateTime?>`.

## Alur singkat

Halaman UI memanggil `repo` (`KegiatanRepository`) → `ApiKegiatanRepository` meneruskan request melalui `CacheClient(ApiClient())` ke FastAPI → jika online (`200`), respons disimpan ke `SqliteCacheStore` dan ditampilkan (`statusOffline = null`) → jika server mati saat `GET`, `CacheClient` mengembalikan cache milik `userId` aktif dan memunculkan banner *offline* → jika mutasi (`POST`/`PUT`/`PATCH`/`DELETE`) berhasil, `versiData.value++` memicu halaman memuat ulang; jika gagal, form tetap terbuka dan `SnackBar` galat ditampilkan.
