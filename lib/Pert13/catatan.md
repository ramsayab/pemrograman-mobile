# Catatan Pertemuan 13: Upload Foto Bukti Struk dan Pengujian Otomatis

## Konsep yang dipelajari

- **Unggahan berkas `multipart/form-data`:** JSON tidak dirancang untuk mengirim berkas biner seperti foto kamera/galeri. Protokol `multipart/form-data` membagi badan HTTP menjadi bagian (*part*) terpisah menggunakan *boundary*, lengkap dengan nama field (`berkas`), nama berkas, dan tipe konten.
- **Prinsip keamanan unggahan (*jangan percaya klien*):** header `Content-Type` maupun nama berkas dari klien mudah dipalsukan (misalnya upaya *path traversal* `../../app/main.py` atau skrip berbahaya yang diberi ekstensi `.jpg`). Backend wajib membatasi ukuran baca (`<= 2 MB`), memverifikasi isi awal berkas lewat **magic bytes** (`FF D8 FF` untuk JPEG, `89 50 4E 47 0D 0A 1A 0A` untuk PNG, `RIFF....WEBP` untuk WebP), serta menyimpan berkas memakai nama acak `UUID` (`uuid4().hex + ekstensi`).
- **Penyimpanan *path* relatif & Docker Volume:** database hanya menyimpan *path* relatif (`uploads/<uuid>.jpg`), sedangkan berkas fisiknya diletakkan di *named volume* Docker (`uploads:/data/uploads`) dan disajikan lewat `StaticFiles`. Dengan *path* relatif, URL gambar tetap valid walaupun alamat host API berbeda antara emulator Android (`10.0.2.2:9000`), browser laptop (`localhost:9000`), dan server produksi.
- **Urutan simpan dua tahap & pembersihan berkas yatim (*orphan files*):** pada pembuatan kegiatan baru di Flutter, data kegiatan disimpan lebih dulu (`POST /kegiatan`) untuk memperoleh `id`, baru foto diunggah ke `POST /kegiatan/{id}/bukti`. Bila kegiatan tetap berhasil tersimpan tetapi foto gagal terunggah, pengguna diberi peringatan tanpa kehilangan data kegiatan. Saat foto diganti atau kegiatan dihapus, berkas lama di disk dihapus **setelah** `db.commit()` berhasil.
- **Piramida pengujian & isolasi database uji:** pengujian backend dijalankan cepat menggunakan `pytest`, `TestClient` (`httpx2`), dan SQLite *in-memory* ber-`StaticPool` melalui `app.dependency_overrides[get_db]`, serta diukur cakupan kodenya menggunakan `pytest-cov` (target `>= 85%`).
- **Pelaporan bulanan & ekspor CSV lintas lapisan:** agregasi bulanan menghitung progres pencapaian target tabungan harian, sementara ekspor CSV disediakan baik di REST API (`GET /laporan/ekspor.csv` dengan `Content-Disposition: attachment`) maupun di tabel Filament mengikuti filter dan pencarian yang sedang aktif.

## Fungsi dan kelas baru yang digunakan

- **Backend FastAPI (`backend/`):**
  - `simpan_bukti(berkas: UploadFile)` dan `hapus_bukti(path_relatif)` (`app/bukti.py`): memeriksa tipe konten, membaca maksimal `maks_ukuran_bukti + 1` byte (menolak `> 2 MB` dengan `413`), memeriksa *magic bytes* (menolak berkas palsu dengan `415`), menyimpan dengan nama `uuid4().hex`, dan menghapus berkas lama.
  - Migrasi `0004_bukti_kegiatan.py` & `app.mount("/uploads", StaticFiles(...))`: menambah kolom `kegiatan.bukti` (`VARCHAR(255)`) dan menyajikan berkas unggahan secara statis.
  - Endpoint `POST /kegiatan/{kegiatan_id}/bukti` (`unggah_bukti()`) dan `DELETE /kegiatan/{kegiatan_id}/bukti` (`hapus_bukti_kegiatan()`): menolak kegiatan bertipe `tanpa` (`400`) serta membersihkan foto lama saat ganti/hapus.
  - Endpoint `GET /laporan/bulanan` (`laporan_bulanan()`) dan `GET /laporan/ekspor.csv` (`ekspor_csv()`): menghitung total transaksi sebulan beserta `hari_target_tercapai` dan mengekspor CSV memakai `csv.writer` + `io.StringIO` (maksimal rentang 366 hari).
  - Suite `pytest` (`tests/conftest.py`, `test_auth.py`, `test_kegiatan.py`, `test_bukti.py`, `test_laporan.py`): memakai fixture `db_session`, `client`, `auth`, dan `kegiatan_contoh`.
- **Mobile Flutter (`mobile/`):**
  - `jenisGambar(namaBerkas)` dan `KegiatanApi.unggahBukti()` / `hapusBukti()`: menyusun `http.MultipartRequest` dengan `MultipartFile.fromBytes('berkas', ...)` dan `MediaType.parse(...)` melalui `_client` (`ApiClient`).
  - `Kegiatan.bukti` & getter `buktiUrl`: menggabungkan `apiUrl` aktif dengan path relatif `uploads/...`.
  - `BuktiStrukField` & `FotoBaru` (`lib/widgets/bukti_struk.dart`): memilih gambar lewat `ImagePicker().pickImage(maxWidth: 1280, imageQuality: 80)`, menampilkan pratinjau `Image.memory` / `Image.network`, ukuran berkas dalam `KB`, serta tampilan layar penuh `InteractiveViewer` (cubit untuk memperbesar).
  - `LaporanApi.bulanan()` & kartu **Bulan ini** pada `LaporanPage`: memuat laporan bulanan secara paralel di `Future.wait` dan menampilkan `LinearProgressIndicator` pencapaian target harian (`X dari Y hari`).
  - `Icons.receipt_long` pada `KegiatanTile`: penanda visual transaksi yang memiliki lampiran foto struk.
- **Dashboard Filament (`admin/`):**
  - `Kegiatan::buktiUrl()` (`config('services.tabungku_api.url')`): membentuk URL publik foto struk dari FastAPI.
  - `ImageColumn::make('bukti')` (`imageHeight(40)`) pada tabel `KegiatanResource` dan `ImageEntry::make('bukti')` (`imageHeight(320)`) pada modal **Lihat** (`infolist`).
  - Action **Ekspor CSV** pada `ManageKegiatans`: memanggil `$this->getFilteredSortedTableQuery()` dan `response()->streamDownload(...)` menggunakan `fputcsv`, diuji dengan `assertFileDownloaded()`.

## Alur singkat

Pengguna memotret/memilih struk di `FormKegiatanPage` (`image_picker` memperkecil lebar ke `1280 px`) → data kegiatan disimpan lebih dulu untuk mendapatkan `id` → `KegiatanApi.unggahBukti()` mengirim `MultipartRequest` ke `POST /kegiatan/{id}/bukti` → FastAPI memvalidasi ukuran & *magic bytes*, menyimpan berkas ke volume `/data/uploads/<uuid>.jpg`, dan mencatat path relatif di kolom `bukti` → foto struk yang sama langsung tampil pada `KegiatanTile` / pratinjau penuh di Flutter maupun pada *thumbnail* tabel dan modal **Lihat** di dashboard Filament.
