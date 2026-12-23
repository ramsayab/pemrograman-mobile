# Praktikum Flutter Pertemuan 13 — Upload Foto Bukti Struk dan Pengujian Otomatis

Implementasi lengkap modul Pertemuan 13 di folder `lib/Pert13-/praktikum/tabungku-cloud/`, membangun di atas hasil Pertemuan 12 (`backend` FastAPI + `admin` Laravel Filament + `mobile` Flutter) dengan penambahan unggahan foto bukti struk (`multipart/form-data`), pratinjau foto di Flutter & Filament, laporan bulanan, ekspor CSV di API & Filament, serta suite pengujian otomatis `pytest --cov`.

## Menjalankan

1. Salin `.env.example` menjadi `.env` pada folder ini dan sesuaikan kredensial lokal.
2. Bangun dan nyalakan semua layanan:
   ```sh
   docker compose up -d --build
   docker compose exec api python -m scripts.seed_demo
   ```
3. Jalankan pengujian otomatis:
   - Backend FastAPI + Coverage (`>= 85%`):
     ```sh
     docker compose exec api pytest --cov=app --cov-report=term-missing
     ```
   - Dashboard Admin (Laravel + Livewire Feature Test):
     ```sh
     docker compose exec admin php artisan test
     ```
   - Mobile Flutter:
     ```sh
     cd mobile
     flutter pub get
     flutter test
     ```
