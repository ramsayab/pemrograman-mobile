# Praktikum Flutter Pertemuan 11 — TabungKu

Implementasi mengikuti modul Pertemuan 11 di folder terpisah, menggunakan backend dan mobile Pertemuan 10 sebagai dasar.

## Menjalankan

1. Salin `.env.example` menjadi `.env` pada folder ini dan isi kredensial lokal.
2. Dari folder ini jalankan `docker compose up -d --build`.
3. Dari `mobile/` jalankan `flutter pub get`, `flutter analyze`, `flutter test`, lalu `flutter run --dart-define=API_URL=http://10.0.2.2:9000`.
4. Pilih **Pengaturan → Target tabungan harian** untuk mengubah target pada profil server.
5. Untuk mode SQLite, jalankan `flutter run --dart-define=MODE_DATA=lokal`.

## Isi pengerjaan

- `mobile/lib/data/kegiatan_repository.dart`: kontrak repository, implementasi API/SQLite, dan `versiData`.
- `mobile/lib/pages/`: halaman hari ini, laporan, form simpan yang mempertahankan isian saat gagal, target akun, dan shell offline.
- `mobile/lib/data/cache_store.dart`, `mobile/lib/services/cache_client.dart`: cache SQLite per akun dan URL, fallback network-first hanya untuk GET, serta store memori untuk test.
- `mobile/test/repository_test.dart`: fake repository dan kasus cache online/offline, isolasi akun, penghapusan cache, serta perubahan versi.
- `backend/app/`: `PATCH /users/me` dengan pembaruan nama/target opsional dan batas target 0–10.000.000.

Folder `../gambar/` disediakan untuk bukti layar fitur dan keadaan offline setelah server dihentikan. Gambar belum dapat direkam pada lingkungan pengerjaan ini karena Flutter/Dart, emulator Android, dan Docker Engine tidak tersedia.
