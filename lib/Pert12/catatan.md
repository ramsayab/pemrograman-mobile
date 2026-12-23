# Catatan Pertemuan 12: Normalisasi Kategori dan Dashboard Admin (Laravel + Filament)

## Konsep yang dipelajari

- **Normalisasi data master kategori:** kategori pengeluaran yang sebelumnya berupa daftar teks tetap di kode Python/Dart dipindahkan ke tabel `kategori` (`id`, `nama`, `urutan`, `aktif`), dan kolom teks `kegiatan.kategori` diganti menjadi *foreign key* `kegiatan.kategori_id`. Admin dapat menambah, mengubah urutan, atau menonaktifkan kategori tanpa perlu merilis ulang aplikasi mobile.
- **Integritas referensial (`ON DELETE RESTRICT`) vs *soft disable*:** kategori yang sudah dirujuk oleh transaksi tidak boleh dihapus agar data historis tidak rusak; sebagai gantinya admin menonaktifkan kategori (`aktif = false`) sehingga kategori tersebut hilang dari pilihan transaksi baru namun tetap terbaca pada transaksi lama.
- **Satu database, dua aplikasi & kepemilikan skema:** FastAPI (untuk mobile) dan Laravel 13 + Filament 5 (untuk admin di browser, dijalankan lewat FrankenPHP di Docker) berbagi database MySQL yang sama. Kepemilikan skema dipisah tegas: Alembic mengelola tabel domain (`users`, `kegiatan`, `kategori`), sedangkan migrasi Laravel hanya mengelola tabel internalnya (`admins`, `sessions`, `cache`, `jobs`).
- **Pemisahan tabel autentikasi (`admins` vs `users`):** login panel admin dipindahkan dari tabel bawaan `users` ke tabel `admins` (`Admin implements FilamentUser`) agar tidak bentrok dengan tabel `users` milik pengguna aplikasi mobile yang password-nya di-hash Argon2 oleh FastAPI.
- **Pencegahan masalah *N+1 query*:** pengambilan daftar kegiatan beserta nama kategorinya menggunakan *eager loading* (`joinedload(Kegiatan.kategori)` di SQLAlchemy dan relasi `belongsTo` Eloquent di Filament) sehingga tidak memicu satu query tambahan per baris kegiatan.
- **Deklarasi panel admin dengan Filament Resource & Widget:** halaman CRUD, tabel *drag-and-drop* (`reorderable`), saklar (`ToggleColumn`), tampilan baca-saja (`infolist`), filter relasi & rentang tanggal, hingga kartu statistik dan grafik (`StatsOverviewWidget`, `ChartWidget`) dibangun secara deklaratif.

## Fungsi dan kelas baru yang digunakan

- **Backend FastAPI & Alembic (`backend/`):**
  - Model `Kategori` dan relasi `Kegiatan.kategori` (`kategori_id` dengan `ondelete="RESTRICT"`) serta properti `@property def nama_kategori` di `app/models.py`.
  - Migrasi `0003_tabel_kategori.py`: `upgrade()` membuat tabel `kategori`, mengisi 5 kategori awal (`op.bulk_insert`), menambah `kategori_id`, memigrasikan teks lama via `UPDATE kegiatan JOIN kategori`, lalu menghapus kolom teks; `downgrade()` memulihkan kolom teks dari hasil *join*.
  - Skema `KategoriOut` dan `validation_alias="nama_kategori"` pada `KegiatanOut` di `app/schemas.py` agar respons JSON tetap menyertakan nama kategori di samping `kategori_id`.
  - Endpoint `GET /kategori` (`daftar_kategori()` di `app/routers/kategori.py`): mengembalikan kategori aktif terurut berdasarkan `(urutan, nama)`.
  - `_cek_kategori()` dan `.options(joinedload(Kegiatan.kategori))` di `app/routers/kegiatan.py`, serta agregasi `JOIN` ke `Kategori` pada `app/routers/laporan.py`.
  - `scripts/seed_demo.py`: mengisi 3 akun demo beserta transaksi 30 hari untuk pengujian dashboard.
- **Mobile Flutter (`mobile/`):**
  - `Kategori` (`id`, `nama`, `fromJson`) dan `kategoriBawaan` (fallback mode lokal SQLite) di `lib/models/kategori.dart`, serta field `kategoriId` pada `Kegiatan`.
  - `KategoriApi.daftar()` (`lib/services/kategori_api.dart`): mengambil `GET /kategori` melalui `CacheClient(ApiClient())` sehingga daftar kategori tetap tersedia saat offline.
  - `KegiatanRepository.daftarKategori()`: kontrak baru pada repository API maupun SQLite.
  - `FutureBuilder<List<Kategori>>` dengan `Wrap` + `ChoiceChip` di `FormKegiatanPage`: merender chip kategori dinamis dari server, menyisipkan kembali kategori lama yang sudah nonaktif saat mengedit kegiatan lama, dan memvalidasi pilihan kategori pengeluaran di `_simpan()`.
- **Dashboard Admin Laravel 13 + Filament 5 (`admin/`):**
  - `Admin` (`canAccessPanel()`), `Pengguna` (`#[Table('users')]`, `UPDATED_AT = null`), `Kategori` (`#[Table('kategori')]`), dan `Kegiatan` (`#[Table('kegiatan')]`) menggunakan PHP *attributes* Laravel 13.
  - `KategoriResource`: CRUD modal (`--simple`), `reorderable('urutan')`, `ToggleColumn::make('aktif')`, `counts('kegiatan')`, `DeleteAction` dengan `->hidden(fn ($record) => $record->kegiatan()->exists())`, dan `BulkAction` nonaktifkan massal.
  - `PenggunaResource`: `canCreate(): false`, pencarian nama & email, agregasi `sum` pengeluaran per pengguna, `ToggleColumn::make('aktif')`, dan `TernaryFilter`.
  - `KegiatanResource`: baca-saja (`canCreate(): false`), `infolist()` untuk `ViewAction`, `DeleteAction`, serta `SelectFilter` (`tipe`, `relationship` `kategori` & `pengguna`) dan `Filter` `rentang_tanggal` dengan dua `DatePicker` + `indicateUsing()`.
  - Widget dashboard (`app/Filament/Widgets/`): `StatsOverview` (4 kartu `Stat` hari ini + *sparkline* 7 hari), `PengeluaranKategoriChart` (`doughnut` dengan `getFilters()` 7/30/365 hari), dan `ArusKasChart` (`line` 14 hari terakhir pemasukan vs pengeluaran).

## Alur singkat

Admin mengelola data master kategori atau status aktif pengguna di dashboard Filament (`:8080/admin`) → perubahan tersimpan langsung di tabel MySQL bersama (`kategori` / `users`) → FastAPI (`:9000`) membaca tabel yang sama (`GET /kategori` menyajikan kategori aktif sesuai urutan baru; `get_current_user` langsung menolak akun nonaktif dengan `403 Forbidden`) → aplikasi Flutter menampilkan chip kategori terbaru di `FormKegiatanPage`, dan setiap kegiatan baru dari HP seketika muncul pada tabel & grafik dashboard admin.
