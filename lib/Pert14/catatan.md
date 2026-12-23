# Catatan Pertemuan 14: Hardening, Deploy dengan Nginx, dan Proyek Akhir

## Konsep yang dipelajari

- **Pemisahan lingkungan pengembangan vs produksi:** pada `docker-compose.prod.yml`, tidak ada *bind mount* kode sumber, Adminer dihapus, paket pengujian (`pytest`, dev Composer) tidak dipasang, `APP_DEBUG=false`, dokumentasi `/docs` serta `/openapi.json` dimatikan, proses FastAPI berjalan sebagai user biasa non-root (`app`, `uid 1000`) dengan beberapa *worker* Uvicorn, dan database MySQL maupun container internal tidak mengekspos port ke luar.
- **Nginx sebagai *Reverse Proxy* satu pintu:** klien (browser maupun aplikasi mobile) hanya berkomunikasi lewat satu port HTTP/HTTPS pada Nginx. Nginx meneruskan request `/api/...` ke FastAPI (`api:8000`) dan `/...` (termasuk `/admin`) ke Laravel + Filament (`admin:8080`).
- **Kepercayaan header `X-Forwarded-*`:** karena aplikasi berada di belakang proxy, Nginx meneruskan identitas asli klien lewat `Host $http_host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`, dan `X-Forwarded-Host`. Uvicorn harus dijalankan dengan `--proxy-headers` dan `--root-path /api`, sedangkan Laravel mengaktifkan `$middleware->trustProxies(at: '*')` agar URL aset CSS/JS Filament dan *redirect* membawa host serta port yang tepat.
- **Hardening keamanan (*fail-fast*, *rate limit*, & header HTTP):** FastAPI menolak menyala di mode produksi bila `JWT_SECRET` masih memakai nilai bawaan atau kurang dari 32 karakter. Nginx membatasi percobaan login `5r/m` (*rate limit* `429 Too Many Requests` untuk mencegah *brute-force*), membatasi ukuran badan request `client_max_body_size 3m`, menyembunyikan versi server (`server_tokens off`), serta menyuntikkan header `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN`, dan `Referrer-Policy`.
- **Pencadangan dan pemulihan (*Backup & Restore*):** skrip pencadangan harus menyimpan baik basis data (`mysqldump --single-transaction | gzip`) maupun volume berkas unggahan (`tar -czf` atas `/data/uploads`), serta wajib diuji pemulihannya (`restore.sh`).
- **Continuous Integration (CI) & Build Rilis Flutter:** workflow GitHub Actions menjalankan *lint* & pengujian backend, analisis & pengujian Flutter, serta *build* image produksi secara otomatis pada setiap *push*/*pull request*. APK rilis dibangun dengan `flutter build apk --release --dart-define=API_URL=http://<SERVER>/api`.
- **Pengembangan fitur Proyek Akhir tiga lapisan (Pengumuman Admin):** penambahan fitur utuh dari migrasi Alembic baru (`0005`), endpoint API terproteksi JWT (`GET /pengumuman`), Filament `PengumumanResource` berstatus tayang, hingga banner pengumuman yang dapat ditutup di aplikasi Flutter beserta pengujian otomatis di ketiga lapisan.

## Fungsi, konfigurasi, dan berkas baru yang digunakan

- **Hardening FastAPI (`backend/`):**
  - `Settings.app_env`, `Settings.cors_origins`, properti `Settings.produksi`, dan `@model_validator(mode="after") def cek_produksi()` (`app/config.py`): memvalidasi `JWT_SECRET` minimal 32 karakter saat `APP_ENV=production`.
  - `FastAPI(docs_url=None if settings.produksi else "/docs", openapi_url=...)` dan `CORSMiddleware` bersyarat (`app/main.py`).
  - `backend/start.sh` & `backend/Dockerfile`: percabangan `APP_ENV=production` (`--workers`, `--proxy-headers`, `--root-path /api`), argumen build `ARG INSTALL_DEV`, dan pembuatan user `uid 1000` (`app`).
  - `tests/test_produksi.py`: menguji penolakan kunci rahasia lemah di produksi dan penonaktifan `/docs`.
- **Proxy & Optimasi Laravel (`admin/`):**
  - `$middleware->trustProxies(at: '*')` di `bootstrap/app.php`.
  - `ARG COMPOSER_NO_DEV` di `admin/Dockerfile` serta `php artisan optimize` dan `php artisan filament:optimize` pada `admin/docker/start.sh` ketika `APP_ENV=production`.
- **Reverse Proxy, Compose Produksi, Backup, & CI:**
  - `nginx/default.conf`: direktif `limit_req_zone`, `limit_req zone=login burst=3 nodelay`, `limit_req_status 429`, `client_max_body_size 3m`, `add_header`, `server_tokens off`, dan `proxy_pass` dengan *trailing slash* pada `location /api/`.
  - `docker-compose.prod.yml`: definisi stack produksi terpisah (`mysql`, `api`, `admin`, `nginx:1.29-alpine`).
  - `scripts/backup.sh` & `scripts/restore.sh`: pencadangan konsisten InnoDB (`mysqldump --single-transaction --no-tablespaces`) beserta arsip `uploads`, dan pemulihannya kembali.
  - `.github/workflows/ci.yml`: pipeline otomatis 3 job (`backend`, `mobile`, `docker`).
- **Fitur Proyek Akhir — Pengumuman (`0005` + API + Filament + Flutter):**
  - Model `Pengumuman`, migrasi `0005_pengumuman.py`, dan endpoint `GET /pengumuman` (`app/routers/pengumuman.py`) yang memfilter pengumuman aktif dalam rentang `mulai_tayang <= hari_ini <= selesai_tayang`.
  - Model Eloquent `Pengumuman` & `PengumumanResource` di Filament dengan badge status dinamis (`Tayang`, `Terjadwal`, `Berakhir`, `Nonaktif`).
  - `PengumumanApi` dan kartu banner pengumuman pada `BerandaPage` di Flutter yang dapat ditutup oleh pengguna, lengkap dengan unit/widget test.

## Alur singkat

Pengguna & admin mengakses satu alamat publik pada Nginx (`:80` / `:8088`) → Nginx memeriksa *rate limit*, batas ukuran unggahan, dan menambahkan header keamanan → request `/api/...` diteruskan ke worker Uvicorn non-root (`app`) sedangkan `/admin` diteruskan ke FrankenPHP Laravel dengan cache teroptimasi → aplikasi Flutter terhubung ke `API_URL=.../api` untuk memuat pengumuman aktif dari admin, transaksi, laporan bulanan, serta foto bukti struk `/api/uploads/...`.
