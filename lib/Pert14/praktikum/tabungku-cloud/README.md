# Praktikum Flutter Pertemuan 14 — Hardening, Deploy dengan Nginx, dan Proyek Akhir (Pengumuman)

Implementasi lengkap modul Pertemuan 14 dan Proyek Akhir **Pengumuman dari Admin** di `lib/Pert14-/praktikum/tabungku-cloud/`.

## Arsitektur Produksi (`docker-compose.prod.yml`)

- **Nginx (`nginx:1.29-alpine`)** satu-satunya pintu masuk (`HTTP_PORT`, mis. `:8088` atau `:80`):
  - `/api/auth/login` → *rate limit* `5r/m` (`429 Too Many Requests`) → `api:8000/auth/login`
  - `/api/...` → FastAPI (`api:8000`, `APP_ENV=production`, user non-root `app` `uid=1000`, `/docs` mati, 2 worker Uvicorn)
  - `/...` & `/admin` → FrankenPHP Laravel 13 + Filament 5 (`admin:8080`, `APP_ENV=production`, `APP_DEBUG=false`, `trustProxies`, config/view/filament cached)
- **MySQL 8.4** berjalan di jaringan internal Docker tanpa mengekspos port ke publik dan tanpa Adminer.

## Fitur Proyek Akhir: Pengumuman dari Admin (3 Lapisan)

1. **Database & API (`backend/`):** Migrasi Alembic `0005_pengumuman.py`, model `Pengumuman`, dan endpoint `GET /pengumuman` (JWT-protected, hanya mengembalikan pengumuman aktif dalam rentang `mulai_tayang <= hari_ini <= selesai_tayang`, diurutkan `penting` lebih dulu).
2. **Dashboard Admin (`admin/`):** `PengumumanResource` di Filament lengkap dengan badge status `Tayang`, `Terjadwal`, `Berakhir`, dan `Nonaktif`.
3. **Aplikasi Mobile (`mobile/`):** `PengumumanApi`, `KegiatanRepository.daftarPengumuman()`, dan banner pengumuman di `BerandaPage` yang dapat ditutup pengguna.

## Menjalankan

- **Pengembangan:** `docker compose up -d --build`
- **Produksi (Nginx):**
  ```sh
  docker compose down
  docker compose -f docker-compose.prod.yml up -d --build
  ```
- **Backup & Restore:**
  ```sh
  sh scripts/backup.sh docker-compose.prod.yml
  sh scripts/restore.sh <WAKTU> docker-compose.prod.yml
  ```
- **Build APK Rilis:**
  ```sh
  cd mobile
  flutter build apk --release --dart-define=API_URL=http://10.0.2.2:8088/api
  ```
